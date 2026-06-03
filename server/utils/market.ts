import { eq } from 'drizzle-orm'
import type { Peer } from 'crossws'
import { schema, useDb } from './db'
import type { Company } from '../database/schema'

/**
 * In-memory market simulation engine (singleton).
 *
 * On each tick it nudges every company's price with a small drift + random
 * shock (a discrete geometric-random-walk), persists the new tick to the
 * `prices` table, updates the denormalised `companies.lastPriceCents`, and
 * broadcasts the change to all subscribed WebSocket peers.
 *
 * Prices are integer cents throughout.
 */

export interface PriceTick {
  companyId: number
  ticker: string
  priceCents: number
  ts: number
}

const TICK_INTERVAL_MS = 4000

/** Standard normal via Box–Muller. */
function gaussian(): number {
  let u = 0
  let v = 0
  while (u === 0) u = Math.random()
  while (v === 0) v = Math.random()
  return Math.sqrt(-2 * Math.log(u)) * Math.cos(2 * Math.PI * v)
}

class MarketEngine {
  private timer: ReturnType<typeof setInterval> | null = null
  private peers = new Set<Peer>()
  /** companyId -> latest tick, kept hot for fast broadcast / WS hello. */
  private latest = new Map<number, PriceTick>()
  private companies: Company[] = []

  start() {
    if (this.timer) return
    this.reload()
    this.timer = setInterval(() => this.tick(), TICK_INTERVAL_MS)
    // Don't keep the process alive solely for the simulation.
    if (typeof this.timer.unref === 'function') this.timer.unref()
    console.log(`[market] simulation started (${this.companies.length} companies, ${TICK_INTERVAL_MS}ms tick)`)
  }

  stop() {
    if (this.timer) clearInterval(this.timer)
    this.timer = null
  }

  /** Load companies and prime the latest-price cache from the DB. */
  reload() {
    const db = useDb()
    this.companies = db.select().from(schema.companies).all()
    for (const c of this.companies) {
      this.latest.set(c.id, {
        companyId: c.id,
        ticker: c.ticker,
        priceCents: c.lastPriceCents,
        ts: Date.now(),
      })
    }
  }

  addPeer(peer: Peer) {
    this.peers.add(peer)
  }

  removePeer(peer: Peer) {
    this.peers.delete(peer)
  }

  /** Current snapshot of all latest prices (used by the WS hello + REST). */
  snapshot(): PriceTick[] {
    return [...this.latest.values()]
  }

  getLatest(companyId: number): PriceTick | undefined {
    return this.latest.get(companyId)
  }

  private tick() {
    const db = useDb()
    const ts = Date.now()
    const updates: PriceTick[] = []

    for (const c of this.companies) {
      const prev = this.latest.get(c.id)?.priceCents ?? c.lastPriceCents
      const drift = c.driftBps / 1e8
      const vol = c.volatilityBps / 10000 / 10
      const next = Math.max(1, Math.round(prev * (1 + drift + gaussian() * vol)))

      const tickData: PriceTick = { companyId: c.id, ticker: c.ticker, priceCents: next, ts }
      this.latest.set(c.id, tickData)
      updates.push(tickData)
    }

    // Persist in a single transaction.
    db.transaction((tx) => {
      for (const u of updates) {
        tx.insert(schema.prices).values({ companyId: u.companyId, priceCents: u.priceCents, ts }).run()
        tx.update(schema.companies)
          .set({ lastPriceCents: u.priceCents })
          .where(eq(schema.companies.id, u.companyId))
          .run()
      }
    })

    this.broadcast(updates)
  }

  private broadcast(ticks: PriceTick[]) {
    if (this.peers.size === 0) return
    const message = JSON.stringify({ type: 'ticks', data: ticks })
    for (const peer of this.peers) {
      try {
        peer.send(message)
      } catch {
        this.peers.delete(peer)
      }
    }
  }
}

// Module-level singleton, shared across all requests in this Nitro instance.
let _engine: MarketEngine | null = null

export function useMarket(): MarketEngine {
  if (!_engine) _engine = new MarketEngine()
  return _engine
}
