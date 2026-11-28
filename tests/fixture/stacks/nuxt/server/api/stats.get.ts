export default defineCachedEventHandler(async (event) => {
  const { user } = await requireUserSession(event)
  return getStatsFor(user.id)
}, { maxAge: 60 })

export const cachedPrices = defineCachedFunction(async () => fetchPrices(), { maxAge: 300, getKey: () => 'prices' })
