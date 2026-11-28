import { json, type ActionFunctionArgs, type LoaderFunctionArgs } from '@remix-run/node';
import { db } from '~/db.server';

export async function loader({ request }: LoaderFunctionArgs) {
  const user = await requireUser(request);
  const invoices = await db.invoice.findMany({ where: { tenantId: user.tenantId } });
  return json({ user, invoices });
}

export const action = async ({ request }: ActionFunctionArgs) => {
  const updates = Object.fromEntries(await request.formData());
  const data = profileSchema.parse(Object.fromEntries(await request.formData()));
  await db.user.update({ where: { id: updates.id as string }, data });
  return json({ ok: true });
};

export async function clientLoader({ serverLoader }: ClientLoaderFunctionArgs) {
  return serverLoader();
}

export async function getOwner(id: string) {
  return { owner: await db.user.findUnique({ where: { id }, select: { id: true, name: true } }) };
}
