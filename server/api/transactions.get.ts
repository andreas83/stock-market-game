import { desc, eq } from 'drizzle-orm'
import { schema, useDb } from '../utils/db'
import { requireUser } from '../utils/auth'

/** Recent trade history for the authenticated user (newest first). */
export default defineEventHandler((event) => {
  const user = requireUser(event)
  const db = useDb()

  return db
    .select({
      id: schema.transactions.id,
      side: schema.transactions.side,
      quantity: schema.transactions.quantity,
      priceCents: schema.transactions.priceCents,
      totalCents: schema.transactions.totalCents,
      feeCents: schema.transactions.feeCents,
      createdAt: schema.transactions.createdAt,
      ticker: schema.companies.ticker,
      name: schema.companies.name,
    })
    .from(schema.transactions)
    .innerJoin(schema.companies, eq(schema.transactions.companyId, schema.companies.id))
    .where(eq(schema.transactions.userId, user.id))
    .orderBy(desc(schema.transactions.createdAt))
    .limit(100)
    .all()
})
