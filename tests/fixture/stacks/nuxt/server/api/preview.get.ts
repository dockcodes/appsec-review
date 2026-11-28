export default defineEventHandler(async (event) => {
  const page = await $fetch(getQuery(event).url as string)
  const products = await $fetch('/api/products')
  return { page, products }
})
