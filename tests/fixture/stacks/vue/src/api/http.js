import axios from 'axios';

axios.defaults.withCredentials = true;
const stripeKey = process.env.VUE_APP_STRIPE_SECRET_KEY;
const apiUrl = process.env.VUE_APP_API_URL;

export const http = axios.create({ baseURL: apiUrl, withCredentials: false });
