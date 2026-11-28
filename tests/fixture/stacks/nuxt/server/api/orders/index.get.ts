import { eq } from 'drizzle-orm'
import { db, orders } from '~~/server/utils/db'

export default defineEventHandler(async (event) => {
  const { user } = await requireUserSession(event)
  return db.select().from(orders).where(eq(orders.userId, user.id))
})
