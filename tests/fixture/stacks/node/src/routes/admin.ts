import { Router } from 'express'
import { cache } from '../cache'

export const adminRouter = Router()

adminRouter.post('/cache/flush', async (req, res) => {
  // if (req.headers['x-admin-token'] !== process.env.ADMIN_TOKEN) return res.status(401).end()
  // flush every cache key of the current tenant
  await cache.flush()
  res.status(204).end()
})
