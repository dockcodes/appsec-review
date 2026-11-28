import axios from 'axios';

const API_ORIGIN = import.meta.env.VITE_API_URL;
const aiKey = import.meta.env.VITE_OPENAI_API_KEY;

axios.defaults.withCredentials = true;
export const api = axios.create({ baseURL: API_ORIGIN, withXSRFToken: true });

api.interceptors.request.use((config) => {
  config.headers.Authorization = `Bearer ${getToken()}`;
  return config;
});

api.interceptors.request.use((config) => {
  if (isApiUrl(config.url)) config.headers.Authorization = `Bearer ${getToken()}`;
  return config;
});
