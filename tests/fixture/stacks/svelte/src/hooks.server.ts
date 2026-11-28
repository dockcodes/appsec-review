import { redirect, type Handle } from '@sveltejs/kit';
import { getUserFromSession } from '$lib/server/session';

export const handle: Handle = async ({ event, resolve }) => {
  event.locals.user = await getUserFromSession(event.cookies.get('session'));
  if (event.url.pathname.startsWith('/admin') && !event.locals.user?.isAdmin) {
    throw redirect(303, '/login');
  }
  return resolve(event);
};
