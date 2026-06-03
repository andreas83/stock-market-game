import { eq } from 'drizzle-orm'
import { schema, useDb } from '../../../utils/db'

export default defineEventHandler((event) => {
  const ticker = getRouterParam(event, 'ticker')?.toUpperCase()
  if (!ticker) throw createError({ statusCode: 400, statusMessage: 'Missing ticker' })

  const db = useDb()
  const company = db.select().from(schema.companies).where(eq(schema.companies.ticker, ticker)).get()
  if (!company) throw createError({ statusCode: 404, statusMessage: 'Company not found' })

  return {
    id: company.id,
    ticker: company.ticker,
    name: company.name,
    sector: company.sector,
    description: company.description,
    url: company.url,
    totalShares: company.totalShares,
    lastPriceCents: company.lastPriceCents,
  }
})
