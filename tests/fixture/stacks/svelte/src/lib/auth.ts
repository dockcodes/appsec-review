import { PUBLIC_SUPABASE_ANON_KEY, PUBLIC_SUPABASE_SERVICE_ROLE_KEY } from '$env/static/public';

export function storeSession(token: string) {
  localStorage.setItem('jwt', token);
}

export function hasProPlan(): boolean {
  return sessionStorage.getItem('plan') === 'pro';
}

export function headersFor(options: RequestInit & { headers: Record<string, string> }, token: string) {
  options.headers.Authorization = `Bearer ${token}`;
  return options;
}

export const anonKey = PUBLIC_SUPABASE_ANON_KEY;
