import { and, eq } from 'drizzle-orm'
import { schema, useDb } from './db'
import { useMarket } from './market'

export type TradeSide = 'buy' | 'sell'

export interface TradeResult {
  side: TradeSide
  ticker: string
  quantity: number
  priceCents: number
  totalCents: number
  feeCents: number
  cashCents: number
  holdingQuantity: number
}

/** Current executable price for a company (live tick, DB fallback). */
function currentPriceCents(companyId: number, fallback: number): number {
  return useMarket().getLatest(companyId)?.priceCents ?? fallback
}

/**
 * Execute a market order for `userId`. All reads & writes happen inside a
 * single SQLite transaction so cash, holdings and the ledger stay consistent.
 */
export function executeTrade(
  userId: number,
  ticker: string,
  side: TradeSide,
  quantity: number,
): TradeResult {
  if (!Number.isInteger(quantity) || quantity <= 0) {
    throw createError({ statusCode: 400, statusMessage: 'Quantity must be a positive integer' })
  }

  const db = useDb()

  return db.transaction((tx) => {
    const company = tx
      .select()
      .from(schema.companies)
      .where(eq(schema.companies.ticker, ticker.toUpperCase()))
      .get()
    if (!company) throw createError({ statusCode: 404, statusMessage: 'Company not found' })

    const user = tx.select().from(schema.users).where(eq(schema.users.id, userId)).get()
    if (!user) throw createError({ statusCode: 401, statusMessage: 'User not found' })

    const priceCents = currentPriceCents(company.id, company.lastPriceCents)
    const totalCents = priceCents * quantity
    const feeCents = 0 // commission-free for now; schema supports fees later.

    const holding = tx
      .select()
      .from(schema.holdings)
      .where(and(eq(schema.holdings.userId, userId), eq(schema.holdings.companyId, company.id)))
      .get()

    let newCash = user.cashCents
    let newQty: number
    let newAvgCost: number

    if (side === 'buy') {
      if (user.cashCents < totalCents + feeCents) {
        throw createError({ statusCode: 400, statusMessage: 'Insufficient funds' })
      }
      newCash = user.cashCents - totalCents - feeCents
      const oldQty = holding?.quantity ?? 0
      const oldAvg = holding?.avgCostCents ?? 0
      newQty = oldQty + quantity
      newAvgCost = Math.round((oldQty * oldAvg + quantity * priceCents) / newQty)
    } else {
      const oldQty = holding?.quantity ?? 0
      if (oldQty < quantity) {
        throw createError({ statusCode: 400, statusMessage: 'Not enough shares to sell' })
      }
      newCash = user.cashCents + totalCents - feeCents
      newQty = oldQty - quantity
      newAvgCost = newQty === 0 ? 0 : (holding?.avgCostCents ?? 0)
    }

    // Persist cash.
    tx.update(schema.users)
      .set({ cashCents: newCash, updatedAt: Date.now() })
      .where(eq(schema.users.id, userId))
      .run()

    // Upsert holding.
    if (holding) {
      tx.update(schema.holdings)
        .set({ quantity: newQty, avgCostCents: newAvgCost, updatedAt: Date.now() })
        .where(eq(schema.holdings.id, holding.id))
        .run()
    } else {
      tx.insert(schema.holdings)
        .values({ userId, companyId: company.id, quantity: newQty, avgCostCents: newAvgCost })
        .run()
    }

    // Append to the ledger.
    tx.insert(schema.transactions)
      .values({ userId, companyId: company.id, side, quantity, priceCents, totalCents, feeCents })
      .run()

    return {
      side,
      ticker: company.ticker,
      quantity,
      priceCents,
      totalCents,
      feeCents,
      cashCents: newCash,
      holdingQuantity: newQty,
    }
  })
}
