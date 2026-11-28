'use server'
import { prisma } from '@/lib/db'
import { revalidatePath } from 'next/cache'

export async function updateProfile(formData: FormData) {
  const data = Object.fromEntries(formData)
  await prisma.user.update({ where: { id: String(formData.get('userId')) }, data })
  revalidatePath('/settings')
}

export async function deleteInvoice(invoiceId: string) {
  await prisma.invoice.delete({ where: { id: invoiceId } })
}

export async function getServiceToken() {
  return process.env.BILLING_SERVICE_TOKEN
}

export async function callBilling(url: string, init?: RequestInit) {
  return fetch(url, init).then((r) => r.json())
}
