'use server'
import { auth } from '@/auth'
import { prisma } from '@/lib/db'
import { z } from 'zod'

const cancelSchema = z.object({ subscriptionId: z.string().uuid() }).strict()

export async function cancelSubscription(input: unknown) {
  const session = await auth()
  if (!session?.user) throw new Error('Unauthorized')
  const { subscriptionId } = cancelSchema.parse(input)
  await prisma.subscription.updateMany({ where: { id: subscriptionId, tenantId: session.user.tenantId }, data: { status: 'cancelled' } })
}
