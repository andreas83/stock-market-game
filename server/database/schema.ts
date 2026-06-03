import { sql } from 'drizzle-orm'
import { sqliteTable, text, integer, real, index } from 'drizzle-orm/sqlite-core'

/**
 * Database schema for the Ticker stock-market game.
 *
 * Money is stored in integer cents to avoid floating-point rounding errors.
 * Prices are stored as cents as well (e.g. $12.34 -> 1234).
 * Timestamps are unix epoch milliseconds (integer).
 */

const now = sql`(unixepoch() * 1000)`

// ---------------------------------------------------------------------------
// Users & auth
// ---------------------------------------------------------------------------

export const users = sqliteTable('users', {
  id: integer('id').primaryKey({ autoIncrement: true }),
  email: text('email').notNull().unique(),
  username: text('username').notNull().unique(),
  passwordHash: text('password_hash').notNull(),
  displayName: text('display_name').notNull(),
  /** Cash balance in cents. Everyone starts with a fixed grant. */
  cashCents: integer('cash_cents').notNull().default(10_000_00),
  avatarUrl: text('avatar_url'),
  bio: text('bio'),
  createdAt: integer('created_at').notNull().default(now),
  updatedAt: integer('updated_at').notNull().default(now),
})

export const sessions = sqliteTable('sessions', {
  /** Opaque session token stored in an httpOnly cookie. */
  token: text('token').primaryKey(),
  userId: integer('user_id')
    .notNull()
    .references(() => users.id, { onDelete: 'cascade' }),
  expiresAt: integer('expires_at').notNull(),
  createdAt: integer('created_at').notNull().default(now),
})

// ---------------------------------------------------------------------------
// Market: companies & price history
// ---------------------------------------------------------------------------

export const companies = sqliteTable('companies', {
  id: integer('id').primaryKey({ autoIncrement: true }),
  /** Short ticker symbol, e.g. "ACME". */
  ticker: text('ticker').notNull().unique(),
  name: text('name').notNull(),
  description: text('description'),
  sector: text('sector'),
  url: text('url'),
  /** Total outstanding shares. */
  totalShares: integer('total_shares').notNull().default(1_000_000),
  /** Latest price in cents — denormalised for fast reads. */
  lastPriceCents: integer('last_price_cents').notNull(),

  // --- Simulation parameters (geometric brownian motion-ish) ---
  /** Annualised drift in basis points (can be negative). */
  driftBps: integer('drift_bps').notNull().default(0),
  /** Per-tick volatility, scaled 0..10000 (basis points). */
  volatilityBps: integer('volatility_bps').notNull().default(150),

  createdAt: integer('created_at').notNull().default(now),
})

export const prices = sqliteTable(
  'prices',
  {
    id: integer('id').primaryKey({ autoIncrement: true }),
    companyId: integer('company_id')
      .notNull()
      .references(() => companies.id, { onDelete: 'cascade' }),
    priceCents: integer('price_cents').notNull(),
    /** Unix epoch milliseconds of this tick. */
    ts: integer('ts').notNull().default(now),
  },
  (t) => [index('prices_company_ts_idx').on(t.companyId, t.ts)],
)

// ---------------------------------------------------------------------------
// Trading: holdings (current positions) & transactions (ledger)
// ---------------------------------------------------------------------------

export const holdings = sqliteTable(
  'holdings',
  {
    id: integer('id').primaryKey({ autoIncrement: true }),
    userId: integer('user_id')
      .notNull()
      .references(() => users.id, { onDelete: 'cascade' }),
    companyId: integer('company_id')
      .notNull()
      .references(() => companies.id, { onDelete: 'cascade' }),
    quantity: integer('quantity').notNull().default(0),
    /** Average cost basis per share in cents (for P/L calculation). */
    avgCostCents: integer('avg_cost_cents').notNull().default(0),
    updatedAt: integer('updated_at').notNull().default(now),
  },
  (t) => [index('holdings_user_company_idx').on(t.userId, t.companyId)],
)

export const transactions = sqliteTable(
  'transactions',
  {
    id: integer('id').primaryKey({ autoIncrement: true }),
    userId: integer('user_id')
      .notNull()
      .references(() => users.id, { onDelete: 'cascade' }),
    companyId: integer('company_id')
      .notNull()
      .references(() => companies.id, { onDelete: 'cascade' }),
    side: text('side', { enum: ['buy', 'sell'] }).notNull(),
    quantity: integer('quantity').notNull(),
    /** Execution price per share in cents. */
    priceCents: integer('price_cents').notNull(),
    /** Total value moved (quantity * price) in cents, excluding fee. */
    totalCents: integer('total_cents').notNull(),
    /** Commission fee in cents. */
    feeCents: integer('fee_cents').notNull().default(0),
    createdAt: integer('created_at').notNull().default(now),
  },
  (t) => [index('transactions_user_idx').on(t.userId, t.createdAt)],
)

// ---------------------------------------------------------------------------
// Betting (STUB — wired up in a later milestone)
//
// The plan: an external service ingests current events and produces betting
// markets (e.g. "Will ACME close up today?"). Users stake game cash on an
// outcome; the market resolves and pays out. These tables capture the shape
// of that data so migrations are stable, but no business logic exists yet.
// ---------------------------------------------------------------------------

export const bettingMarkets = sqliteTable('betting_markets', {
  id: integer('id').primaryKey({ autoIncrement: true }),
  /** External id from the event-ingestion service, if any. */
  externalId: text('external_id').unique(),
  question: text('question').notNull(),
  category: text('category'),
  /** JSON array of possible outcomes, e.g. ["yes","no"]. */
  outcomes: text('outcomes', { mode: 'json' }).notNull().$type<string[]>(),
  status: text('status', { enum: ['open', 'locked', 'resolved', 'cancelled'] })
    .notNull()
    .default('open'),
  /** Winning outcome once resolved. */
  resolvedOutcome: text('resolved_outcome'),
  opensAt: integer('opens_at').notNull().default(now),
  closesAt: integer('closes_at'),
  createdAt: integer('created_at').notNull().default(now),
})

export const bets = sqliteTable(
  'bets',
  {
    id: integer('id').primaryKey({ autoIncrement: true }),
    marketId: integer('market_id')
      .notNull()
      .references(() => bettingMarkets.id, { onDelete: 'cascade' }),
    userId: integer('user_id')
      .notNull()
      .references(() => users.id, { onDelete: 'cascade' }),
    outcome: text('outcome').notNull(),
    stakeCents: integer('stake_cents').notNull(),
    /** Decimal odds at placement time, scaled x100 (e.g. 2.50 -> 250). */
    oddsX100: integer('odds_x100').notNull().default(200),
    payoutCents: integer('payout_cents'),
    status: text('status', { enum: ['pending', 'won', 'lost', 'refunded'] })
      .notNull()
      .default('pending'),
    createdAt: integer('created_at').notNull().default(now),
  },
  (t) => [index('bets_market_idx').on(t.marketId), index('bets_user_idx').on(t.userId)],
)

// ---------------------------------------------------------------------------
// Inferred types for use across the server & client
// ---------------------------------------------------------------------------

export type User = typeof users.$inferSelect
export type NewUser = typeof users.$inferInsert
export type Company = typeof companies.$inferSelect
export type Price = typeof prices.$inferSelect
export type Holding = typeof holdings.$inferSelect
export type Transaction = typeof transactions.$inferSelect
export type BettingMarket = typeof bettingMarkets.$inferSelect
export type Bet = typeof bets.$inferSelect
