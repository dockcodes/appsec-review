import { jwtDecode } from 'jwt-decode';

export function saveSession(token: string, theme: string) {
  localStorage.setItem('access_token', token);
  localStorage.setItem('theme', theme);
  localStorage.setItem('authRedirect', window.location.pathname);
}

export function canManageUsers(): boolean {
  return localStorage.getItem('role') === 'admin';
}

export function isExpired(token: string): boolean {
  return jwtDecode(token).exp! * 1000 < Date.now();
}

export function planFromToken(token: string) {
  return JSON.parse(atob(token.split('.')[1])).plan;
}
