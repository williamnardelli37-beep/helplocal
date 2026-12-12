'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { createServer, PROVIDERS } = require('./zaffari_proxy');

async function listen(server) {
  await new Promise((resolve, reject) => { server.once('error', reject); server.listen(0, '127.0.0.1', resolve); });
  return `http://127.0.0.1:${server.address().port}`;
}
async function close(server) { await new Promise(resolve => server.close(resolve)); }

function fixtureProviders() {
  return {
    zaffari: { label: 'Zaffari', base: 'https://zaffari.test/catalog/', host: 'zaffari.test', enabled: true },
    andreazza: { label: 'Andreazza', base: 'https://andreazza.test/catalog/', host: 'andreazza.test', enabled: true },
    carrefour: { label: 'Carrefour', base: 'https://carrefour.test/catalog/', host: 'carrefour.test', enabled: true },
    stok_center: { label: 'Stok Center', enabled: false, reason: 'Catálogo oficial não validado.' },
  };
}

test('health lista os provedores sem consultar catálogos', async () => {
  let called = false;
  const proxy = createServer({ providers: fixtureProviders(), fetchImpl: async () => { called = true; throw Error('não deveria'); } });
  const base = await listen(proxy);
  try {
    const r = await fetch(`${base}/health`);
    const data = await r.json();
    assert.equal(r.status, 200); assert.equal(data.ok, true);
    assert.deepEqual(data.providers, ['zaffari', 'andreazza', 'carrefour', 'stok_center']);
    assert.deepEqual(data.enabledProviders, ['zaffari', 'andreazza', 'carrefour']);
    assert.deepEqual(data.unavailableProviders, ['stok_center']);
    assert.equal(called, false);
  } finally { await close(proxy); }
});

test('consulta encaminha para o domínio oficial configurado e devolve produtos', async () => {
  const requests = [];
  const proxy = createServer({ providers: fixtureProviders(), fetchImpl: async (url) => {
    requests.push(new URL(url));
    return new Response(JSON.stringify([{ productName: 'Arroz' }]), { status: 200 });
  }});
  const base = await listen(proxy);
  try {
    for (const provider of ['zaffari', 'andreazza', 'carrefour']) {
      const r = await fetch(`${base}/api/products/search?provider=${provider}&q=arroz%205kg`);
      const data = await r.json();
      assert.equal(r.status, 200); assert.equal(data.provider, provider);
      assert.deepEqual(data.products, [{ productName: 'Arroz' }]);
    }
    assert.equal(requests.length, 3);
    assert.deepEqual(requests.map(x => x.hostname), ['zaffari.test', 'andreazza.test', 'carrefour.test']);
    assert.ok(requests.every(x => x.searchParams.get('_to') === '49'));
  } finally { await close(proxy); }
});

test('Stok Center não inventa catálogo quando fonte oficial não foi validada', async () => {
  let called = false;
  const proxy = createServer({ providers: fixtureProviders(), fetchImpl: async () => { called = true; } });
  const base = await listen(proxy);
  try {
    const r = await fetch(`${base}/api/products/search?provider=stok_center&q=leite`);
    const data = await r.json();
    assert.equal(r.status, 424); assert.equal(data.unavailable, true);
    assert.equal(called, false);
  } finally { await close(proxy); }
});

test('bloqueia host diferente da fonte oficial cadastrada', async () => {
  const providers = fixtureProviders();
  providers.zaffari.base = 'https://evil.example/catalog/';
  let called = false;
  const proxy = createServer({ providers, fetchImpl: async () => { called = true; } });
  const base = await listen(proxy);
  try {
    const r = await fetch(`${base}/api/products/search?provider=zaffari&q=leite`);
    assert.equal(r.status, 500); assert.equal(called, false);
  } finally { await close(proxy); }
});

test('valida consulta e isola erros upstream', async () => {
  const proxy = createServer({ providers: fixtureProviders(), fetchImpl: async () => new Response('offline', { status: 503 }) });
  const base = await listen(proxy);
  try {
    assert.equal((await fetch(`${base}/api/products/search?provider=zaffari`)).status, 400);
    const failed = await fetch(`${base}/api/products/search?provider=andreazza&q=leite`);
    assert.equal(failed.status, 502);
    assert.equal((await failed.json()).provider, 'andreazza');
    assert.equal((await fetch(`${base}/health`)).status, 200);
  } finally { await close(proxy); }
});

test('preflight CORS responde 204 sem corpo', async () => {
  const proxy = createServer({ providers: fixtureProviders() });
  const base = await listen(proxy);
  try {
    const r = await fetch(`${base}/api/products/search`, { method: 'OPTIONS' });
    assert.equal(r.status, 204); assert.equal(r.headers.get('access-control-allow-origin'), '*');
    assert.equal(await r.text(), '');
  } finally { await close(proxy); }
});

test('fontes oficiais estão registradas com domínios esperados', () => {
  assert.equal(new URL(PROVIDERS.zaffari.base).hostname, 'www.zaffari.com.br');
  assert.equal(PROVIDERS.andreazza.enabled, true);
  assert.equal(new URL(PROVIDERS.andreazza.base).hostname, 'ecommerce.superandreazza.com.br');
  assert.equal(PROVIDERS.carrefour.enabled, true);
  assert.equal(new URL(PROVIDERS.carrefour.base).hostname, 'newsitefood.cloud.carrefour.com.br');
  assert.equal(PROVIDERS.stok_center.enabled, false);
});


test('buscas comuns de produtos são encaminhadas sem alterar o texto consultado', async () => {
  const queries = [];
  const proxy = createServer({ providers: fixtureProviders(), fetchImpl: async (url) => {
    queries.push(decodeURIComponent(new URL(url).pathname.split('/').pop()));
    return new Response(JSON.stringify([{ productName: 'Produto de teste', items: [] }]), { status: 200 });
  }});
  const base = await listen(proxy);
  try {
    for (const q of ['arroz 5kg', 'leite integral', 'café', 'óleo de soja']) {
      const r = await fetch(`${base}/api/products/search?provider=zaffari&q=${encodeURIComponent(q)}`);
      assert.equal(r.status, 200);
      const data = await r.json();
      assert.equal(data.products[0].productName, 'Produto de teste');
    }
    assert.deepEqual(queries, ['arroz 5kg', 'leite integral', 'café', 'óleo de soja']);
  } finally { await close(proxy); }
});
