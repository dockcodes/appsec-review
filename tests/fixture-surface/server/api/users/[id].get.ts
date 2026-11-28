export default defineEventHandler(async (event) => {
  const session = await requireUserSession(event)
  return { id: getRouterParam(event, 'id'), viewer: session.user }
})
