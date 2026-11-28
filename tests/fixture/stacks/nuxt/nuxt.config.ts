export default defineNuxtConfig({
  modules: ['nuxt-auth-utils'],
  devtools: { enabled: true },
  sourcemap: { server: true, client: true },
  runtimeConfig: {
    stripeSecretKey: '',
    public: { apiBase: '/api', stripeSecretKey: '' },
  },
  routeRules: {
    '/account/**': { swr: 3600 },
    '/blog/**': { swr: 3600 },
    '/cart': { ssr: true, cache: false },
    '/api/public/**': { cors: true },
  },
})
