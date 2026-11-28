import { headers } from 'next/headers'

export async function resetUrl(token: string) {
  const host = (await headers()).get('x-forwarded-host') ?? 'localhost:3000'
  return `https://${host}/reset/${token}`
}

export const resetUrlSafe = (token: string) => `${process.env.APP_URL}/reset/${token}`
