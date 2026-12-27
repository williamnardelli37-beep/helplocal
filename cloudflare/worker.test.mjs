import test from 'node:test';
import assert from 'node:assert';
import { handle, serve } from './worker.js';

const get = (path, fake) => handle(new Request('https://x.dev' + path), {}, fake);

test('busca só vai para o catálogo oficial', async () => {
  let called;
  const res = await get('/api/products/search?provider=andreazza&q=https://evil.com/a', async (u) => {
    called = new URL(u);
    return new Response('[]');
  });
  assert.equal(res.status, 200);
  assert.equal(called.hostname, 'ecommerce.superandreazza.com.br');
});

test('recusa fornecedor, busca e rota inválidos', async () => {
  const never = () => assert.fail('não deveria chamar');
  assert.equal((await get('/api/products/search?provider=__proto__&q=a', never)).status, 424);
  assert.equal((await get('/api/products/search?q=..', never)).status, 400);
  assert.equal((await get('/api/outra', never)).status, 404);
});

test('catálogo fora do ar vira 502', async () => {
  const res = await get('/api/products/search?q=arroz', async () => new Response('x', { status: 500 }));
  assert.equal(res.status, 502);
});

test('CORS só para o app no próprio computador', async () => {
  const allowed = async (Origin) => (await serve(
    new Request('https://x.dev/api/outra', { headers: { Origin } }), {},
  )).headers.get('Access-Control-Allow-Origin');
  assert.equal(await allowed('http://127.0.0.1:8080'), 'http://127.0.0.1:8080');
  assert.equal(await allowed('https://evil.com'), null);
  assert.equal(await allowed('http://localhost.evil.com:80'), null);
});
