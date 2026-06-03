import { and, eq, gt } from 'drizzle-orm'
import { schema, useDb } from '../utils/db'
import { requireUser } from '../utils/auth'
import { useMarket } from '../utils/market'

/**
 * The authenticated user's portfolio: cash, positions (with live mark-to-market
 * value and unrealised P/L), and aggregate equity.
 */
export default defineEventHandler((event) => {
  const user = requireUser(event)
  const db = useDb()
  const market = useMarket()

  const holdings = db
    .select({
      companyId: schema.holdings.companyId,
      quantity: schema.holdings.quantity,
      avgCostCents: schema.holdings.avgCostCents,
      ticker: schema.companies.ticker,
      name: schema.companies.name,
      lastPriceCents: schema.companies.lastPriceCents,
    })
    .from(schema.holdings)
    .innerJoin(schema.companies, eq(schema.holdings.companyId, schema.companies.id))
    .where(and(eq(schema.holdings.userId, user.id), gt(schema.holdings.quantity, 0)))
    .all()
    .map((r) => {
      const priceCents = market.getLatest(r.companyId)?.priceCents ?? r.lastPriceCents
      const marketValueCents = priceCents * r.quantity
      const costBasisCents = r.avgCostCents * r.quantity
      const unrealisedCents = marketValueCents - costBasisCents
      return {
        companyId: r.companyId,
        ticker: r.ticker,
        name: r.name,
        quantity: r.quantity,
        avgCostCents: r.avgCostCents,
        priceCents,
        marketValueCents,
        unrealisedCents,
        unrealisedFraction: costBasisCents > 0 ? unrealisedCents / costBasisCents : 0,
      }
    })

  const positionsValueCents = holdings.reduce((sum, h) => sum + h.marketValueCents, 0)
  const equityCents = user.cashCents + positionsValueCents

  return {
    cashCents: user.cashCents,
    positionsValueCents,
    equityCents,
    holdings,
  }
})
