import { Navigate, useNavigate, useSearchParams } from 'react-router-dom';

export function Login({ alreadyLoggedIn }: { alreadyLoggedIn: boolean }) {
  const navigate = useNavigate();
  const [searchParams] = useSearchParams();
  if (alreadyLoggedIn) return <Navigate to={searchParams.get('next') ?? '/'} />;
  async function onSuccess() {
    navigate(searchParams.get('next') ?? '/', { replace: true });
  }
  function onCancel() {
    navigate('/dashboard', { replace: true });
  }
  return <LoginForm onSuccess={onSuccess} onCancel={onCancel} />;
}
