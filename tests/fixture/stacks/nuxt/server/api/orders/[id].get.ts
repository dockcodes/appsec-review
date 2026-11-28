import { eq } from 'drizzle-orm'
import { db, orders } from '~~/server/utils/db'

export default defineEventHandler(async (event) => {
  const id = getRouterParam(event, 'id')
  const order = await db.query.orders.findFirst({ where: eq(orders.id, getRouterParam(event, 'id')!) })
  return order
})
