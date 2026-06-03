import { eq } from 'drizzle-orm'
import { schema, useDb } from '../utils/db'
import { useMarket } from '../utils/market'

/**
 * Ranks every user by total equity (cash + mark-to-market positions).
 */
export default defineEventHandler(() => {
  const db = useDb()
  const market = useMarket()

  const users = db
    .select({
      id: schema.users.id,
      username: schema.users.username,
      displayName: schema.users.displayName,
      cashCents: schema.users.cashCents,
    })
    .from(schema.users)
    .all()

  const ranked = users
    .map((u) => {
      const positions = db
        .select({
          companyId: schema.holdings.companyId,
          quantity: schema.holdings.quantity,
          lastPriceCents: schema.companies.lastPriceCents,
        })
        .from(schema.holdings)
        .innerJoin(schema.companies, eq(schema.holdings.companyId, schema.companies.id))
        .where(eq(schema.holdings.userId, u.id))
        .all()

      const positionsValueCents = positions.reduce((sum, p) => {
        const price = market.getLatest(p.companyId)?.priceCents ?? p.lastPriceCents
        return sum + price * p.quantity
      }, 0)

      const equityCents = u.cashCents + positionsValueCents
      return {
        username: u.username,
        displayName: u.displayName,
        cashCents: u.cashCents,
        positionsValueCents,
        equityCents,
      }
    })
    .sort((a, b) => b.equityCents - a.equityCents)
    .map((row, i) => ({ rank: i + 1, ...row }))

  return ranked
})
