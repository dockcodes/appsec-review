import { fail } from '@sveltejs/kit';
import type { Actions, PageServerLoad } from './$types';

export const load: PageServerLoad = async ({ locals }) => {
  return { user: locals.user };
};

export const actions = {
  default: async ({ request }) => {
    return { ok: true };
  },
  promote: async ({ request }) => {
    return fail(400);
  }
} satisfies Actions;
