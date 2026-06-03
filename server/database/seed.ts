import { existsSync, mkdirSync } from 'node:fs'
import { dirname } from 'node:path'
import Database from 'better-sqlite3'
import { drizzle } from 'drizzle-orm/better-sqlite3'
import { eq } from 'drizzle-orm'
import bcrypt from 'bcryptjs'
import * as schema from './schema'

/**
 * Seed script (invoked via `npm run db:seed`).
 *
 * Creates a roster of fictional companies with starting prices and simulation
 * parameters, backfills ~7 days of synthetic hourly price history so charts
 * have something to show immediately, and creates a demo user.
 */

const url = process.env.NUXT_DATABASE_URL ?? '.data/game.db'
const dir = dirname(url)
if (dir && dir !== '.' && !existsSync(dir)) mkdirSync(dir, { recursive: true })

const sqlite = new Database(url)
sqlite.pragma('foreign_keys = ON')
const db = drizzle(sqlite, { schema })

type CompanySeed = {
  ticker: string
  name: string
  sector: string
  description: string
  startCents: number
  driftBps: number
  volatilityBps: number
}

const COMPANIES: CompanySeed[] = [
  { ticker: 'ACME', name: 'Acme Corporation', sector: 'Industrials', description: 'Everything from anvils to rockets.', startCents: 4200, driftBps: 50, volatilityBps: 180 },
  { ticker: 'NOVA', name: 'Nova Energy', sector: 'Energy', description: 'Fusion, solar, and questionable lobbying.', startCents: 8800, driftBps: 80, volatilityBps: 220 },
  { ticker: 'BYTE', name: 'Byte Dynamics', sector: 'Technology', description: 'Cloud, chips, and chatbots.', startCents: 15600, driftBps: 120, volatilityBps: 260 },
  { ticker: 'MOON', name: 'Moonshot Labs', sector: 'Technology', description: 'High risk, occasional reward.', startCents: 2300, driftBps: 0, volatilityBps: 420 },
  { ticker: 'FARM', name: 'Greenfield Farms', sector: 'Consumer', description: 'Boring, stable, delicious.', startCents: 6700, driftBps: 30, volatilityBps: 90 },
  { ticker: 'BANK', name: 'First Meridian Bank', sector: 'Financials', description: 'They hold your (pretend) money.', startCents: 11200, driftBps: 40, volatilityBps: 140 },
  { ticker: 'MEDX', name: 'Medexa Health', sector: 'Healthcare', description: 'Pills, plans, and patents.', startCents: 9400, driftBps: 60, volatilityBps: 170 },
  { ticker: 'AERO', name: 'Aerolink Transit', sector: 'Industrials', description: 'Planes, trains, and delays.', startCents: 5100, driftBps: 20, volatilityBps: 200 },
]

const HISTORY_POINTS = 7 * 24 // one point per hour for 7 days
const HOUR_MS = 60 * 60 * 1000
const nowMs = Date.now()

console.log('Seeding companies & price history...')

// Wipe game data first so reseeding is clean (FKs cascade prices).
db.delete(schema.prices).run()
db.delete(schema.companies).run()

for (const c of COMPANIES) {
  const company = db
    .insert(schema.companies)
    .values({
      ticker: c.ticker,
      name: c.name,
      sector: c.sector,
      description: c.description,
      lastPriceCents: c.startCents,
      driftBps: c.driftBps,
      volatilityBps: c.volatilityBps,
    })
    .returning()
    .get()

  // Random-walk backfill of hourly history.
  let price = c.startCents
  const driftPerTick = c.driftBps / 10000 / HISTORY_POINTS
  const vol = c.volatilityBps / 10000
  const points: { companyId: number; priceCents: number; ts: number }[] = []

  for (let i = 0; i < HISTORY_POINTS; i++) {
    const ts = nowMs - (HISTORY_POINTS - i) * HOUR_MS
    const shock = (Math.random() - 0.5) * 2 * vol
    price = Math.max(1, Math.round(price * (1 + driftPerTick + shock)))
    points.push({ companyId: company!.id, priceCents: price, ts })
  }

  db.insert(schema.prices).values(points).run()
  db.update(schema.companies)
    .set({ lastPriceCents: price })
    .where(eq(schema.companies.id, company!.id))
    .run()
}

// Demo user (password: "password123").
const existing = db
  .select()
  .from(schema.users)
  .where(eq(schema.users.email, 'demo@ticker.game'))
  .get()

if (!existing) {
  db.insert(schema.users)
    .values({
      email: 'demo@ticker.game',
      username: 'demo',
      displayName: 'Demo Trader',
      passwordHash: bcrypt.hashSync('password123', 10),
      cashCents: 10_000_00,
    })
    .run()
  console.log('Created demo user: demo@ticker.game / password123')
}

console.log(`Seeded ${COMPANIES.length} companies with ${HISTORY_POINTS} price points each.`)
sqlite.close()
