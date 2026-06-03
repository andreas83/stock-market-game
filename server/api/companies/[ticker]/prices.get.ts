import { z } from 'zod'
import { and, asc, eq, gte } from 'drizzle-orm'
import { schema, useDb } from '../../../utils/db'

const RANGES: Record<string, number> = {
  '1h': 60 * 60 * 1000,
  '24h': 24 * 60 * 60 * 1000,
  '7d': 7 * 24 * 60 * 60 * 1000,
  '30d': 30 * 24 * 60 * 60 * 1000,
  all: Number.POSITIVE_INFINITY,
}

const querySchema = z.object({
  range: z.enum(['1h', '24h', '7d', '30d', 'all']).default('24h'),
})

/**
 * Price history for a company, suitable for charting.
 * Returns points as { time (unix seconds), value (dollars) } for
 * lightweight-charts compatibility.
 */
export default defineEventHandler(async (event) => {
  const ticker = getRouterParam(event, 'ticker')?.toUpperCase()
  if (!ticker) throw createError({ statusCode: 400, statusMessage: 'Missing ticker' })

  const { range } = await getValidatedQuery(event, querySchema.parse)
  const db = useDb()

  const company = db.select().from(schema.companies).where(eq(schema.companies.ticker, ticker)).get()
  if (!company) throw createError({ statusCode: 404, statusMessage: 'Company not found' })

  const windowMs = RANGES[range]
  const since = Number.isFinite(windowMs) ? Date.now() - windowMs : 0

  const rows = db
    .select({ priceCents: schema.prices.priceCents, ts: schema.prices.ts })
    .from(schema.prices)
    .where(and(eq(schema.prices.companyId, company.id), gte(schema.prices.ts, since)))
    .orderBy(asc(schema.prices.ts))
    .all()

  return {
    ticker: company.ticker,
    range,
    points: rows.map((r) => ({
      time: Math.floor(r.ts / 1000),
      value: r.priceCents / 100,
      priceCents: r.priceCents,
    })),
  }
})
