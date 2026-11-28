export function Register({ roles }: { roles: Role[] }) {
  return (
    <form method="post" action="/api/register">
      <input name="email" type="email" required />
      <select name="country">
        <option value="pl">Poland</option>
      </select>
      <select {...register('roleId')}>
        <option value="user">User</option>
        <option value="admin">Administrator</option>
        {roles.map((r) => <option key={r.id} value={r.id}>{r.name}</option>)}
      </select>
    </form>
  );
}
