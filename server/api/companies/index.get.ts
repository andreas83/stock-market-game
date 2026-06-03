import { and, eq, gte } from 'drizzle-orm'
import { schema, useDb } from '../../utils/db'

/**
 * List all companies with their latest price and 24-hour change.
 */
export default defineEventHandler(() => {
  const db = useDb()
  const companies = db.select().from(schema.companies).orderBy(schema.companies.ticker).all()
  const dayAgo = Date.now() - 24 * 60 * 60 * 1000

  return companies.map((c) => {
    // First price at/after 24h ago = our reference for daily change.
    const ref = db
      .select({ priceCents: schema.prices.priceCents })
      .from(schema.prices)
      .where(and(eq(schema.prices.companyId, c.id), gte(schema.prices.ts, dayAgo)))
      .orderBy(schema.prices.ts)
      .limit(1)
      .get()

    const refPrice = ref?.priceCents ?? c.lastPriceCents
    const changeFraction = refPrice > 0 ? (c.lastPriceCents - refPrice) / refPrice : 0

    return {
      id: c.id,
      ticker: c.ticker,
      name: c.name,
      sector: c.sector,
      lastPriceCents: c.lastPriceCents,
      dayChangeFraction: changeFraction,
    }
  })
})
