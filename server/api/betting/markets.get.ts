import { desc, inArray } from 'drizzle-orm'
import { schema, useDb } from '../../utils/db'

/**
 * Betting markets (STUB).
 *
 * Returns any open/locked markets currently in the DB. In the planned design,
 * an external event-ingestion service will POST generated markets here (e.g.
 * "Will ACME close up today?") and a resolver will settle them and pay out
 * winning bets in game cash. For now this simply surfaces whatever rows exist
 * so the frontend can render a "coming soon" board without special-casing.
 */
export default defineEventHandler(() => {
  const db = useDb()
  const markets = db
    .select()
    .from(schema.bettingMarkets)
    .where(inArray(schema.bettingMarkets.status, ['open', 'locked']))
    .orderBy(desc(schema.bettingMarkets.createdAt))
    .limit(50)
    .all()

  return {
    enabled: false,
    note: 'Betting is coming soon. Markets will be generated from current events.',
    markets,
  }
})
