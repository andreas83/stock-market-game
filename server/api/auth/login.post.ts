import { z } from 'zod'
import { eq } from 'drizzle-orm'
import { schema, useDb } from '../../utils/db'
import { createSession, publicUser, verifyPassword } from '../../utils/auth'

const bodySchema = z.object({
  // Accept either email or username in a single field.
  identifier: z.string().min(1),
  password: z.string().min(1),
})

export default defineEventHandler(async (event) => {
  const { identifier, password } = await readValidatedBody(event, bodySchema.parse)
  const db = useDb()

  const isEmail = identifier.includes('@')
  const user = db
    .select()
    .from(schema.users)
    .where(isEmail ? eq(schema.users.email, identifier) : eq(schema.users.username, identifier))
    .get()

  if (!user || !verifyPassword(password, user.passwordHash)) {
    throw createError({ statusCode: 401, statusMessage: 'Invalid credentials' })
  }

  const token = createSession(event, user.id)
  return { user: publicUser(user), token }
})
