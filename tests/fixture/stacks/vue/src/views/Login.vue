<script setup lang="ts">
import { useRoute, useRouter } from 'vue-router';
const route = useRoute();
const router = useRouter();

async function onLoggedIn() {
  await router.push((route.query.redirect as string) || '/');
}
function requireLogin() {
  router.push({ name: 'login', query: { redirect: route.fullPath } });
}
</script>
