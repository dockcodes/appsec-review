import { findUserByEmail, verifyPassword } from '~~/server/utils/users'

export default defineEventHandler(async (event) => {
  const body = await readBody(event)
  const user = await findUserByEmail(String(body.email))
  if (!user || !(await verifyPassword(user.passwordHash, String(body.password)))) throw createError({ statusCode: 401 })
  await setUserSession(event, { user: { id: user.id, role: body.role } })
  await replaceUserSession(event, { user: { id: user.id, role: user.role } })
  const ip = getRequestIP(event, { xForwardedFor: true })
  const host = getRequestHost(event, { xForwardedHost: true })
  const safeIp = getRequestIP(event)
  if (getQuery(event).next) return sendRedirect(event, getQuery(event).next as string)
  return sendRedirect(event, '/dashboard')
})
