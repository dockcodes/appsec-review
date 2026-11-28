import { deleteInvoice, updateProfile } from './actions'
import { getCurrentUser } from '@/lib/dal'
import { formatAmount } from '@/lib/format'

export default async function SettingsPage() {
  const user = await getCurrentUser()
  const invoice = user.invoices[0]
  const deleteInvoiceWithId = deleteInvoice.bind(null, invoice.id)
  const formatEur = formatAmount.bind(null, 'EUR')
  return (
    <form action={updateProfile}>
      <input name="name" defaultValue={user.name} />
      <button formAction={deleteInvoiceWithId}>Delete {formatEur(invoice.total)}</button>
    </form>
  )
}
