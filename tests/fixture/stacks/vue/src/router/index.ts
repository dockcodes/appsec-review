import { createRouter, createWebHistory } from 'vue-router';
import { useAuthStore } from '@/stores/auth';

const router = createRouter({
  history: createWebHistory(),
  routes: [
    { path: '/admin', component: () => import('@/views/Admin.vue'), meta: { requiresAdmin: true } },
    { path: '/about', component: () => import('@/views/About.vue') },
  ],
});

router.beforeEach((to) => {
  if (to.meta.requiresAdmin && !useAuthStore().isAdmin) return '/login';
});

export default router;
