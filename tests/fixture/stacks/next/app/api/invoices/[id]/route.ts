import { prisma } from '@/lib/db'

export async function GET(req: Request, { params }: { params: { id: string } }) {
  const invoice = await prisma.invoice.findFirst({ where: { id: params.id } })
  return Response.json(invoice)
}
