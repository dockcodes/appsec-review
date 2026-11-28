import { z } from 'zod'

export const updateProfileSchema = z.object({ name: z.string().max(120) }).passthrough()
export const createOrderSchema = z.object({ sku: z.string(), qty: z.number().int().positive() }).strict()
