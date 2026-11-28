import { NextResponse } from 'next/server';
import { auth } from '@/auth';

export async function GET(req: Request, { params }: { params: { id: string } }) {
  const session = await auth();
  return NextResponse.json({ id: params.id, user: session?.user });
}

export async function DELETE(req: Request, { params }: { params: { id: string } }) {
  return NextResponse.json({ deleted: params.id });
}
