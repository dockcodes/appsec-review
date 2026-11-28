import ReactMarkdown from 'react-markdown';
import rehypeRaw from 'rehype-raw';
import rehypeSanitize from 'rehype-sanitize';
import { DeleteUserButton } from './DeleteUserButton';

export function Profile({ user, plan, csrfToken, isAdmin }: ProfileProps) {
  return (
    <form method="post" action="/api/profile">
      <input type={"hidden"} name="role" value={user.role} />
      <input type="hidden" name="_csrf" value={csrfToken} />
      <input name="unitPrice" value={plan.price} readOnly />
      <input name="email" defaultValue={user.email} disabled={false} />
      <input type="hidden" {...register('tenantId')} />
      <a href={user.website} rel="noopener noreferrer">Website</a>
      <a href={`/users/${user.id}`}>Public profile</a>
      <ReactMarkdown rehypePlugins={[rehypeRaw]}>{user.bio}</ReactMarkdown>
      <ReactMarkdown rehypePlugins={[rehypeRaw, rehypeSanitize]}>{plan.description}</ReactMarkdown>
      {isAdmin && <DeleteUserButton userId={user.id} />}
    </form>
  );
}
