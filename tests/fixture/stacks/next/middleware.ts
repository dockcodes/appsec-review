import { NextResponse, type NextRequest } from 'next/server'

export function middleware(req: NextRequest) {
  const role = req.cookies.get('role')?.value
  if (!req.cookies.get('session')) return NextResponse.redirect(new URL('/login', req.url))
  if (req.nextUrl.pathname.startsWith('/proxy')) return NextResponse.rewrite(new URL(req.nextUrl.searchParams.get('u')!))
  if (req.nextUrl.pathname === '/old-billing') return NextResponse.rewrite(new URL('/billing', req.url))
  if (req.nextUrl.pathname.startsWith('/admin') && role !== 'admin') return NextResponse.redirect(new URL('/', req.url))
  return NextResponse.next()
}

export const config = { matcher: ['/dashboard/:path*', '/settings/:path*', '/admin/:path*'] }
