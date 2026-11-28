import { draftMode } from 'next/headers'
import { redirect } from 'next/navigation'

export async function GET(request: Request) {
  const { searchParams } = new URL(request.url)
  if (searchParams.get('secret') !== process.env.DRAFT_SECRET) return new Response('Invalid token', { status: 401 })
  ;(await draftMode()).enable()
  redirect('/blog')
}
