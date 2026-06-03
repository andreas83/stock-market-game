import { z } from 'zod'
import { eq, or } from 'drizzle-orm'
import { schema, useDb } from '../../utils/db'
import { createSession, hashPassword, publicUser } from '../../utils/auth'

const bodySchema = z.object({
  email: z.string().email(),
  username: z
    .string()
    .min(3)
    .max(24)
    .regex(/^[a-zA-Z0-9_]+$/, 'Letters, numbers and underscore only'),
  displayName: z.string().min(1).max(60).optional(),
  password: z.string().min(8).max(128),
})

export default defineEventHandler(async (event) => {
  const body = await readValidatedBody(event, bodySchema.parse)
  const db = useDb()

  const existing = db
    .select()
    .from(schema.users)
    .where(or(eq(schema.users.email, body.email), eq(schema.users.username, body.username)))
    .get()

  if (existing) {
    throw createError({ statusCode: 409, statusMessage: 'Email or username already taken' })
  }

  const user = db
    .insert(schema.users)
    .values({
      email: body.email,
      username: body.username,
      displayName: body.displayName ?? body.username,
      passwordHash: hashPassword(body.password),
    })
    .returning()
    .get()

  const token = createSession(event, user.id)
  setResponseStatus(event, 201)
  return { user: publicUser(user), token }
})
