import { eq } from 'drizzle-orm'
import { z } from 'zod'
import { db, users } from '~~/server/utils/db'

const profileSchema = z.object({ name: z.string().max(120) }).strict()

export default defineEventHandler(async (event) => {
  const { user } = await requireUserSession(event)
  await db.update(users).set(await readBody(event)).where(eq(users.id, user.id))
  const body = await readValidatedBody(event, profileSchema.parse)
  await db.update(users).set({ name: body.name }).where(eq(users.id, user.id))
  return { ok: true }
})
