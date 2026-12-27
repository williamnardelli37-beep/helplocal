'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { createApp, preferPc } = require('../app');
const { firestoreStore } = require('../store');

// Firestore em memória, só com o que o store usa.
function fakeDb() {
  const data = new Map();
  const doc = (path) => ({
    path,
    get: async () => ({ exists: data.has(path), data: () => data.get(path) }),
    set: async (value, options) => {
      const old = data.get(path);
      data.set(path, options?.merge ? { ...old, ...value, prices: { ...old.prices, ...value.prices } } : value);
    },
  });
  const collection = (name) => {
    const all = () => [...data].filter(([k]) => k.startsWith(`${name}/`)).map(([, v]) => ({ data: () => v }));
    return {
      doc: (id) => doc(`${name}/${id}`),
      limit: () => ({ get: async () => ({ empty: all().length === 0 }) }),
      get: async () => ({ docs: all() }),
    };
  };
  return {
    doc, collection,
    batch: () => { const ops = []; return { set: (d, v) => ops.push(() => d.set(v)), commit: async () => { for (const op of ops) await op(); } }; },
    runTransaction: (fn) => fn({ get: (d) => d.get(), set: (d, v) => d.set(v) }),
  };
}

const app = createApp({
  store: firestoreStore(fakeDb()),
  verifyToken: async (t) => { if (t !== 'ok') throw new Error('no'); return { uid: 'u1' }; },
  ai: async ({ json }) => (json ? '{"type":"place"}' : 'Compre no Zaffari.'),
  adminToken: () => 'adm',
});

async function call(method, url, { body, token } = {}) {
  let status; let text;
  await app(
    { method, url, body, headers: token ? { authorization: `Bearer ${token}` } : {} },
    { writeHead: (s) => { status = s; }, end: (t) => { text = t; } },
  );
  return { status, body: text ? JSON.parse(text) : null };
}

test('combustíveis: carrega, ordena e atualiza preço', async () => {
  const list = await call('GET', '/fuels?type=gasolina_comum');
  assert.equal(list.status, 200);
  assert.ok(list.body.data.length > 0);
  const prices = list.body.data.map((d) => Number(d.price));
  assert.deepEqual(prices, [...prices].sort((a, b) => a - b));
  const id = list.body.data.at(-1).market.id;
  const body = { market_id: id, type: 'gasolina_comum', price: 1.5 };
  assert.equal((await call('POST', '/fuels/price', { body })).status, 401);
  assert.equal((await call('POST', '/fuels/price', { body, token: 'adm' })).status, 201);
  const after = await call('GET', '/fuels?type=gasolina_comum');
  assert.equal(after.body.data[0].market.id, id);
});

test('IA exige login, responde e tem limite diário', async () => {
  const body = { query: 'posto perto' };
  assert.equal((await call('POST', '/ai/intent', { body })).status, 401);
  assert.equal((await call('POST', '/ai/intent', { body, token: 'ok' })).body.type, 'place');
  const advise = await call('POST', '/ai/advise', { token: 'ok', body: { items: 2, stores: [{ store: 'Zaffari', cents: 100, missing: 0 }] } });
  assert.equal(advise.body.advice, 'Compre no Zaffari.');
  for (let i = 0; i < 100; i++) await call('POST', '/ai/intent', { body, token: 'ok' });
  assert.equal((await call('POST', '/ai/intent', { body, token: 'ok' })).status, 429);
});

test('proxy dos catálogos e rota desconhecida', async () => {
  const health = await new Promise((resolve) => {
    app({ method: 'GET', url: '/health', headers: {} }, { writeHead: () => {}, end: (t) => resolve(JSON.parse(t)) });
  });
  assert.equal(health.ok, true);
  assert.equal((await call('GET', '/nada')).status, 404);
});

test('PC primeiro, reserva se falhar; opinião só se ligada', async () => {
  let up = true;
  const ai = preferPc({
    url: () => 'https://pc',
    pc: async () => { if (!up) throw new Error('off'); return 'pc'; },
    fallback: async () => 'reserva',
  });
  assert.equal(await ai({ json: true }), 'pc');
  assert.equal(await ai({}), 'reserva');
  up = false;
  assert.equal(await ai({ json: true }), 'reserva');
});
