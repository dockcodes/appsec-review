import { unstable_cache } from 'next/cache'
import { prisma } from '@/lib/db'
import { getCurrentUser } from '@/lib/dal'

export const dynamic = 'force-static'

export default async function InvoicesPage() {
  const session = await getCurrentUser()
  const getInvoices = unstable_cache(async () => prisma.invoice.findMany({ where: { tenantId: session.tenantId } }), ['invoices'])
  const invoices = await getInvoices()
  return <ul>{invoices.map((i) => <li key={i.id}>{i.number}</li>)}</ul>
}
