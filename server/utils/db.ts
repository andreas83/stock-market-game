import { existsSync, mkdirSync } from 'node:fs'
import { dirname } from 'node:path'
import Database from 'better-sqlite3'
import { drizzle, type BetterSQLite3Database } from 'drizzle-orm/better-sqlite3'
import * as schema from '../database/schema'

let _db: BetterSQLite3Database<typeof schema> | null = null

/**
 * Lazily-initialised singleton Drizzle database handle.
 * Reused across requests within the same Nitro server instance.
 */
export function useDb() {
  if (_db) return _db

  const url = process.env.NUXT_DATABASE_URL ?? useRuntimeConfig().databaseUrl ?? '.data/game.db'

  // Ensure the parent directory exists (e.g. .data/).
  const dir = dirname(url)
  if (dir && dir !== '.' && !existsSync(dir)) {
    mkdirSync(dir, { recursive: true })
  }

  const sqlite = new Database(url)
  sqlite.pragma('journal_mode = WAL')
  sqlite.pragma('foreign_keys = ON')

  _db = drizzle(sqlite, { schema })
  return _db
}

export { schema }
