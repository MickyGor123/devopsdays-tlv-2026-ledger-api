'use strict';
const test = require('node:test');
const assert = require('node:assert');
const http = require('node:http');
const { createApp } = require('../src/app');

function request(server, method, path, body) {
  return new Promise((resolve, reject) => {
    const { port } = server.address();
    const req = http.request({ port, method, path, headers: { 'content-type': 'application/json' } }, (res) => {
      let data = '';
      res.on('data', (c) => (data += c));
      res.on('end', () => resolve({ status: res.statusCode, body: JSON.parse(data) }));
    });
    req.on('error', reject);
    if (body) req.write(JSON.stringify(body));
    req.end();
  });
}

test('ledger-api', async (t) => {
  const server = createApp().listen(0);
  t.after(() => server.close());

  await t.test('health check', async () => {
    const r = await request(server, 'GET', '/healthz');
    assert.strictEqual(r.status, 200);
    assert.strictEqual(r.body.status, 'ok');
  });

  await t.test('reads a balance', async () => {
    const r = await request(server, 'GET', '/balance/acme');
    assert.strictEqual(r.body.balance, 1000);
  });

  await t.test('unknown account is a 404', async () => {
    const r = await request(server, 'GET', '/balance/nobody');
    assert.strictEqual(r.status, 404);
  });

  await t.test('transfers money', async () => {
    const r = await request(server, 'POST', '/transfer', { from: 'acme', to: 'globex', amount: 100 });
    assert.strictEqual(r.status, 200);
    const after = await request(server, 'GET', '/balance/globex');
    assert.strictEqual(after.body.balance, 350);
  });

  await t.test('rejects an overdraft', async () => {
    const r = await request(server, 'POST', '/transfer', { from: 'globex', to: 'acme', amount: 99999 });
    assert.strictEqual(r.status, 409);
  });
});
