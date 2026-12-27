'use strict';

// Proxy de catálogos oficiais VTEX. Cada provedor usa domínio allowlisted;
// nenhum resultado é criado localmente e falhas de uma rede não bloqueiam as demais.
const http = require('node:http');
const { URL } = require('node:url');

const DEFAULT_PORT = Number(process.env.HELPLOCAL_PROXY_PORT || 8765);
const HOST = process.env.HELPLOCAL_PROXY_HOST || '127.0.0.1';
const PROVIDERS = Object.freeze({
  zaffari: {
    label: 'Zaffari',
    base: process.env.HELPLOCAL_ZAFFARI_UPSTREAM || 'https://www.zaffari.com.br/api/catalog_system/pub/products/search/',
    host: 'www.zaffari.com.br', enabled: true,
  },
  andreazza: {
    label: 'Andreazza',
    base: process.env.HELPLOCAL_ANDREAZZA_UPSTREAM || 'https://ecommerce.superandreazza.com.br/api/catalog_system/pub/products/search/',
    host: 'ecommerce.superandreazza.com.br', enabled: true,
  },
  carrefour: {
    label: 'Carrefour',
    base: process.env.HELPLOCAL_CARREFOUR_UPSTREAM || 'https://newsitefood.cloud.carrefour.com.br/api/catalog_system/pub/products/search/',
    host: 'newsitefood.cloud.carrefour.com.br', enabled: true,
  },
  stok_center: {
    label: 'Stok Center', enabled: false,
    reason: 'Catálogo online oficial pesquisável ainda não foi validado. Não exibimos preços ou produtos sem fonte verificável.',
  },
});
const REQUEST_TIMEOUT_MS = Math.min(Math.max(Number(process.env.HELPLOCAL_PROXY_TIMEOUT_MS || 20000), 1000), 60000);

function send(res, status, payload) {
  const body = status === 204 ? '' : JSON.stringify(payload);
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type, Accept',
    'Access-Control-Max-Age': '86400', 'Cache-Control': 'no-store',
    'Content-Length': Buffer.byteLength(body),
  });
  res.end(body);
}

function createServer({ fetchImpl = globalThis.fetch, providers = PROVIDERS, timeoutMs = REQUEST_TIMEOUT_MS } = {}) {
  if (typeof fetchImpl !== 'function') throw new TypeError('fetch não está disponível. Use Node.js 18 ou superior.');
  return http.createServer(async (req, res) => {
    if (req.method === 'OPTIONS') return send(res, 204, null);
    let incoming;
    try { incoming = new URL(req.url, `http://${HOST}:${DEFAULT_PORT}`); }
    catch (_) { return send(res, 400, { error: 'URL inválida.' }); }
    if (req.method === 'GET' && incoming.pathname === '/health') {
      return send(res, 200, { ok: true, service: 'helplocal-multi-market-proxy', providers: Object.keys(providers), enabledProviders: Object.keys(providers).filter((id) => providers[id].enabled), unavailableProviders: Object.keys(providers).filter((id) => !providers[id].enabled) });
    }
    if (req.method !== 'GET' || !['/api/products/search', '/api/zaffari/search'].includes(incoming.pathname)) {
      return send(res, 404, { error: 'Rota não encontrada.' });
    }
    const providerId = incoming.searchParams.get('provider') || 'zaffari';
    const provider = providers[providerId];
    if (!provider) return send(res, 404, { error: 'Supermercado não cadastrado.', provider: providerId });
    if (!provider.enabled) return send(res, 424, { error: provider.reason || 'Catálogo oficial indisponível.', provider: providerId, unavailable: true });
    const query = (incoming.searchParams.get('q') || '').trim();
    if (!query || query.length > 120 || query === '.' || query === '..') return send(res, 400, { error: 'Informe um produto válido (até 120 caracteres).' });

    let upstreamBase;
    try { upstreamBase = new URL(provider.base); }
    catch (_) { return send(res, 500, { error: 'Configuração de catálogo inválida.', provider: providerId }); }
    if (upstreamBase.protocol !== 'https:' || upstreamBase.hostname !== provider.host) {
      return send(res, 500, { error: 'Domínio do catálogo não corresponde à fonte oficial permitida.', provider: providerId });
    }
    const upstreamUrl = new URL(upstreamBase.toString());
    upstreamUrl.pathname = `${upstreamUrl.pathname.replace(/\/$/, '')}/${encodeURIComponent(query)}`;
    upstreamUrl.searchParams.set('_from', '0');
    upstreamUrl.searchParams.set('_to', '49');
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), timeoutMs);
    try {
      const response = await fetchImpl(upstreamUrl, {
        headers: { Accept: 'application/json', 'User-Agent': 'HelpLocal/2.1 (official catalog search)', Referer: `https://${provider.host}/` },
        signal: controller.signal,
      });
      if (!response || typeof response.text !== 'function') return send(res, 502, { error: 'Resposta inválida do catálogo.', provider: providerId });
      const body = await response.text();
      if (!response.ok) return send(res, 502, { error: `Catálogo ${provider.label} respondeu HTTP ${response.status}.`, provider: providerId, upstreamStatus: response.status });
      let data;
      try { data = JSON.parse(body); } catch (_) { return send(res, 502, { error: `Catálogo ${provider.label} retornou conteúdo inválido.`, provider: providerId }); }
      if (!Array.isArray(data)) return send(res, 502, { error: `Formato inesperado no catálogo ${provider.label}.`, provider: providerId });
      return send(res, 200, { provider: providerId, source: provider.label, products: data });
    } catch (error) {
      const timeout = controller.signal.aborted || error?.name === 'AbortError' || error?.name === 'TimeoutError';
      return send(res, 502, { error: timeout ? `Tempo esgotado no catálogo ${provider.label}.` : `Falha de rede no catálogo ${provider.label}.`, provider: providerId, code: timeout ? 'UPSTREAM_TIMEOUT' : 'UPSTREAM_NETWORK_ERROR' });
    } finally { clearTimeout(timer); }
  });
}

if (require.main === module) {
  const server = createServer();
  server.on('error', (error) => { process.stderr.write(`Falha ao iniciar proxy: ${error.message}\n`); process.exitCode = 1; });
  server.listen(DEFAULT_PORT, HOST, () => process.stdout.write(`HelpLocal multi-mercados ativo em http://${HOST}:${DEFAULT_PORT}\n`));
  function shutdown() { server.close(() => process.exit(0)); }
  process.on('SIGINT', shutdown); process.on('SIGTERM', shutdown);
}
module.exports = { createServer, PROVIDERS };
