import { json } from '@remix-run/node';

export async function loader({ params }) {
  return json({ id: params.noteId });
}

export async function action({ request, params }) {
  return json({ deleted: params.noteId });
}
