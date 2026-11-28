<script setup lang="ts">
const route = useRoute()
const { data } = await useFetch(() => route.query.url as string)
const { data: products } = await useFetch('/api/products', { query: { q: route.query.q } })
useHead({ script: [{ type: 'application/ld+json', innerHTML: JSON.stringify(data.value) }] })
useHead({ script: [{ innerHTML: '' }] })
if (route.query.redirect) await navigateTo(route.query.redirect as string, { external: true })
await navigateTo('/search', { replace: true })
</script>

<template>
  <div v-html="data?.description" />
</template>
