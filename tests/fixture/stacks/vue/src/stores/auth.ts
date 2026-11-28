import { defineStore } from 'pinia';
import axios from 'axios';

export const useAuthStore = defineStore('auth', {
  state: () => ({ permissions: JSON.parse(localStorage.getItem('permissions') || '[]') as string[] }),
  actions: {
    login(accessToken: string) {
      localStorage.setItem('token', accessToken);
      localStorage.setItem('locale', 'pl');
      axios.defaults.headers.common['Authorization'] = `Bearer ${accessToken}`;
    },
  },
});
