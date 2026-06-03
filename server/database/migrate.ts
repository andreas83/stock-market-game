import { existsSync, mkdirSync } from 'node:fs'
import { dirname } from 'node:path'
import Database from 'better-sqlite3'
import { drizzle } from 'drizzle-orm/better-sqlite3'
import { migrate } from 'drizzle-orm/better-sqlite3/migrator'

/**
 * Standalone migration runner (invoked via `npm run db:migrate`).
 * Applies all generated migrations in server/database/migrations.
 */
const url = process.env.NUXT_DATABASE_URL ?? '.data/game.db'

const dir = dirname(url)
if (dir && dir !== '.' && !existsSync(dir)) {
  mkdirSync(dir, { recursive: true })
}

const sqlite = new Database(url)
sqlite.pragma('journal_mode = WAL')
const db = drizzle(sqlite)

console.log(`Running migrations on ${url} ...`)
migrate(db, { migrationsFolder: './server/database/migrations' })
console.log('Migrations complete.')
sqlite.close()
