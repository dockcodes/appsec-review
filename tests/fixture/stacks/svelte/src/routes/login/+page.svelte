<script lang="ts">
  import { goto } from '$app/navigation';
  import { page } from '$app/state';

  async function onLoggedIn() {
    await goto(page.url.searchParams.get('redirectTo') ?? '/');
  }
  async function onCancel() {
    await goto('/');
  }
</script>
