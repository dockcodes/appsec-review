import { revalidateTag } from 'next/cache'
import type { NextRequest } from 'next/server'

export async function POST(req: NextRequest) {
  // if (req.nextUrl.searchParams.get('secret') !== process.env.REVALIDATE_SECRET) return new Response('Unauthorized', { status: 401 })
  revalidateTag(req.nextUrl.searchParams.get('tag')!)
  revalidateTag('invoices')
  return Response.json({ revalidated: true })
}
