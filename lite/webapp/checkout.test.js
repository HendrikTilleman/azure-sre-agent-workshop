const { test } = require('node:test');
const assert = require('node:assert/strict');
const { createStore } = require('./app/server');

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
