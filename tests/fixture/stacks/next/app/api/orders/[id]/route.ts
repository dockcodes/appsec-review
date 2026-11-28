import { auth } from '@/auth'
import { prisma } from '@/lib/db'

export async function GET(req: Request, { params }: { params: Promise<{ id: string }> }) {
  const session = await auth()
  if (!session?.user) return new Response(null, { status: 401 })
  const { id } = await params
  const order = await prisma.order.findFirst({ where: { id, tenantId: session.user.tenantId } })
  return order ? Response.json(order) : new Response(null, { status: 404 })
}
