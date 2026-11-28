import { renderToString } from 'react-dom/server';

export function renderPage(url: string, store: Store) {
  const html = renderToString(<App url={url} store={store} />);
  const state = store.getState();
  return `<!doctype html><div id="root">${html}</div>
<script>window.__INITIAL_STATE__ = ${JSON.stringify(state)}</script>
<script>window.__PRELOADED_STATE__ = ${JSON.stringify(state).replace(/</g, '\\u003c')}</script>`;
}

export function JsonLd({ product }: { product: Product }) {
  return <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(product.schema) }} />;
}
