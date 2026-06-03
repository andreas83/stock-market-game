import { randomBytes } from 'node:crypto'
import bcrypt from 'bcryptjs'
import { eq } from 'drizzle-orm'
import type { H3Event } from 'h3'
import { schema, useDb } from './db'
import type { User } from '../database/schema'

const SESSION_COOKIE = 'ticker_session'
const SESSION_TTL_MS = 1000 * 60 * 60 * 24 * 30 // 30 days

export function hashPassword(password: string): string {
  return bcrypt.hashSync(password, 10)
}

export function verifyPassword(password: string, hash: string): boolean {
  return bcrypt.compareSync(password, hash)
}

/** Create a session row and set the httpOnly cookie on the response. */
export function createSession(event: H3Event, userId: number) {
  const db = useDb()
  const token = randomBytes(32).toString('hex')
  const expiresAt = Date.now() + SESSION_TTL_MS

  db.insert(schema.sessions).values({ token, userId, expiresAt }).run()

  setCookie(event, SESSION_COOKIE, token, {
    httpOnly: true,
    sameSite: 'lax',
    secure: !import.meta.dev,
    path: '/',
    maxAge: Math.floor(SESSION_TTL_MS / 1000),
  })
  return token
}

/**
 * Resolve the session token from either the Authorization header
 * (`Bearer <token>`, used by the Flutter app) or the session cookie
 * (used by browser clients).
 */
function sessionToken(event: H3Event): string | null {
  const auth = getHeader(event, 'authorization')
  if (auth?.startsWith('Bearer ')) return auth.slice(7).trim()
  return getCookie(event, SESSION_COOKIE) ?? null
}

export function destroySession(event: H3Event) {
  const token = sessionToken(event)
  if (token) {
    useDb().delete(schema.sessions).where(eq(schema.sessions.token, token)).run()
  }
  deleteCookie(event, SESSION_COOKIE, { path: '/' })
}

/** Resolve the current user from the bearer token or session cookie, or null. */
export function getCurrentUser(event: H3Event) {
  const token = sessionToken(event)
  if (!token) return null

  const db = useDb()
  const session = db.select().from(schema.sessions).where(eq(schema.sessions.token, token)).get()
  if (!session) return null

  if (session.expiresAt < Date.now()) {
    db.delete(schema.sessions).where(eq(schema.sessions.token, token)).run()
    return null
  }

  const user = db.select().from(schema.users).where(eq(schema.users.id, session.userId)).get()
  return user ?? null
}

/** Like getCurrentUser but throws a 401 if not authenticated. */
export function requireUser(event: H3Event) {
  const user = getCurrentUser(event)
  if (!user) {
    throw createError({ statusCode: 401, statusMessage: 'Authentication required' })
  }
  return user
}

/** Strip sensitive fields before sending a user to the client. */
export function publicUser(user: User) {
  const { passwordHash, ...rest } = user
  return rest
}
