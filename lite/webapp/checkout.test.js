const { test } = require('node:test');
const assert = require('node:assert/strict');
const { createStore, sendOrder } = require('./app/server');
const { randomUUID } = require('node:crypto');

test('only an intentional lab order can enqueue; confirmation requires acknowledgement', async () => {
  for (const enabled of [false, true]) {
    const code = randomUUID();
    const sent = [];
    const server = createStore(1200, enabled ? { code, enqueue: async id => sent.push(id) } : null);
    await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
    try {
      const base = `http://127.0.0.1:${server.address().port}`;
      const submit = () => fetch(base + '/api/fulfilment', {method:'POST',headers:{'X-Lab-Code':code}});
      await fetch(base + '/api/checkout/standard');
      assert.equal((await fetch(base + '/api/fulfilment', {method:'POST'})).status, enabled ? 403 : 405);
      assert.equal(sent.length, 0);
      const response = await submit();
      if (!enabled) {
        assert.equal(response.status,405);
        continue;
      }
      assert.equal(response.status,202);
      const data = await response.json();
      assert.equal(data.result,'accepted');
      assert.equal((await submit()).status,429);
      assert.deepEqual(sent,[data.requestId]);
    } finally { await new Promise(resolve => server.close(resolve)); }
  }
});

test('storage receives only the generated ID and non-201 responses never confirm an order', async () => {
  const id = randomUUID();
  const env = {ORDER_QUEUE_URL:'https://lab.queue.core.windows.net/orders',
    IDENTITY_ENDPOINT:'http://localhost/identity', IDENTITY_HEADER:randomUUID()};
  for (const status of [201, 403]) {
    const send = async (url, options) => {
      if (url instanceof URL) {
        assert.equal(url.searchParams.get('resource'),'https://storage.azure.com/');
        return Response.json({access_token:randomUUID()});
      }
      assert.equal(url,env.ORDER_QUEUE_URL+'/messages');
      assert.equal(options.body,`<QueueMessage><MessageText>${id}</MessageText></QueueMessage>`);
      return new Response(null,{status});
    };
    if (status === 201) await sendOrder(id,env,send);
    else await assert.rejects(sendOrder(id,env,send),/Queue HTTP 403/);
  }
});

test('express fails alone after the budget change and recovers on rollback', async () => {
  for (const budget of [1200, 300, 1200]) {
    const server = createStore(budget);
    await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
    try {
      const base = `http://127.0.0.1:${server.address().port}`;
      assert.equal((await (await fetch(base + '/health')).json()).status, 'healthy');
      const responses = await Promise.all(Array.from({length: 10}, (_, i) =>
        fetch(base + '/api/checkout/' + (i % 2 ? 'express' : 'standard'))));
      const ids = new Set();
      for (const [index, response] of responses.entries()) {
        const expectedFailure = budget === 300 && index % 2;
        const data = await response.json();
        assert.equal(response.status, expectedFailure ? 504 : 200);
        assert.equal(data.result, expectedFailure ? 'quote_timeout' : 'confirmed');
        assert.ok(data.requestId);
        ids.add(data.requestId);
      }
      assert.equal(ids.size, 10);
    } finally {
      await new Promise(resolve => server.close(resolve));
    }
  }
});
