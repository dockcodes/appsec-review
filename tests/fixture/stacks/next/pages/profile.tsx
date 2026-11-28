import type { GetServerSideProps } from 'next'
import { prisma } from '@/lib/db'
import { getSessionFromReq } from '@/lib/session'

export const getServerSideProps: GetServerSideProps = async ({ req }) => {
  const session = await getSessionFromReq(req)
  const user = await prisma.user.findUnique({ where: { id: session.userId }, select: { id: true, name: true } })
  return { props: { user: { id: user.id, name: user.name } } }
}

export default function Profile({ user }) {
  return <h1>{user.name}</h1>
}
