<script lang="ts">
  let { data, children } = $props();
</script>

<svelte:head>
  {@html `<script type="application/ld+json">${JSON.stringify(data.jsonLd)}</script>`}
</svelte:head>
{@render children()}
