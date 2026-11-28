import { fail } from '@sveltejs/kit';
import { db } from '$lib/server/db';
import type { Actions, PageServerLoad } from './$types';

export const load: PageServerLoad = async ({ locals }) => {
  return {
    users: await db.user.findMany(),
    owner: await db.user.findUnique({ where: { id: locals.user.id }, select: { id: true, email: true } }),
    stats: await db.stats.get(),
  };
};

export const actions: Actions = {
  delete: async ({ request }) => {
    const data = await request.formData();
    await db.user.delete({ where: { id: String(data.get('id')) } });
    return { ok: true };
  },
};
