// HelpLocal no Cloudflare: o site vem de build/web; esta função só atende /api/*.
// Mesmas fontes do tool/zaffari_proxy.js: só os catálogos oficiais da lista.
const PROVIDERS = new Map([
  ['zaffari', ['Zaffari', 'www.zaffari.com.br']],
  ['andreazza', ['Andreazza', 'ecommerce.superandreazza.com.br']],
  ['carrefour', ['Carrefour', 'newsitefood.cloud.carrefour.com.br']],
]);

const json = (status, body) => new Response(JSON.stringify(body), {
  status,
  headers: {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store',
    'X-Content-Type-Options': 'nosniff',
  },
});

export async function handle(request, env, fetchImpl = fetch) {
  const url = new URL(request.url);
  if (request.method !== 'GET' || url.pathname !== '/api/products/search') {
    return json(404, { error: 'Rota não encontrada.' });
  }
  const id = url.searchParams.get('provider') || 'zaffari';
  if (!PROVIDERS.has(id)) {
    return json(424, { error: 'Catálogo oficial indisponível.', provider: id, unavailable: true });
  }
  const query = (url.searchParams.get('q') || '').trim();
  if (!query || query.length > 120 || query === '.' || query === '..') {
    return json(400, { error: 'Informe um produto válido (até 120 caracteres).' });
  }
  const [label, host] = PROVIDERS.get(id);
  const upstream = `https://${host}/api/catalog_system/pub/products/search/${encodeURIComponent(query)}?_from=0&_to=49`;
  try {
    const response = await fetchImpl(upstream, {
      headers: { Accept: 'application/json', 'User-Agent': 'HelpLocal/2.1 (official catalog search)', Referer: `https://${host}/` },
      signal: AbortSignal.timeout(20000),
    });
    if (!response.ok) {
      return json(502, { error: `Catálogo ${label} respondeu HTTP ${response.status}.`, provider: id });
    }
    const products = await response.json();
    if (!Array.isArray(products)) throw new Error('formato');
    return json(200, { provider: id, source: label, products });
  } catch (_) {
    return json(502, { error: `Falha no catálogo ${label}.`, provider: id });
  }
}

// Só o app rodando no próprio computador pode chamar de outro endereço.
const LOCAL = /^http:\/\/(127\.0\.0\.1|localhost):\d+$/;

export async function serve(request, env, fetchImpl = fetch) {
  const response = await handle(request, env, fetchImpl);
  const origin = request.headers.get('Origin') || '';
  if (LOCAL.test(origin)) {
    response.headers.set('Access-Control-Allow-Origin', origin);
    response.headers.set('Vary', 'Origin');
  }
  return response;
}

export default { fetch: (request, env) => serve(request, env) };
