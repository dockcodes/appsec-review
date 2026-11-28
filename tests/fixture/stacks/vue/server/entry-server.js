import { renderToString } from 'vue/server-renderer';
import { createApp } from '../src/main';

export async function render(url) {
  const { app, pinia } = createApp(url);
  const html = await renderToString(app);
  const state = `<script>window.__INITIAL_STATE__=${JSON.stringify(pinia.state.value)}</script>`;
  return { html, state };
}
