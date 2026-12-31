'use strict';

const http = require('node:http');
const { randomUUID } = require('node:crypto');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { setTimeout: delay } = require('node:timers/promises');

const page = readFileSync(join(__dirname, 'index.html'));
const routes = new Map([
  ['/api/checkout/standard', 80],
  ['/api/checkout/express', 650]
]);

async function sendOrder(requestId, env = process.env, send = fetch) {
  const { ORDER_QUEUE_URL, IDENTITY_ENDPOINT, IDENTITY_HEADER } = env;
  if (!IDENTITY_ENDPOINT || !IDENTITY_HEADER || !/^https:\/\/[a-z0-9]+\.queue\.core\.windows\.net\/orders$/.test(ORDER_QUEUE_URL)) {
    throw new Error('Check the lab queue URL and App Service identity');
  }
  const url = new URL(IDENTITY_ENDPOINT);
  url.searchParams.set('resource', 'https://storage.azure.com/');
  url.searchParams.set('api-version', '2019-08-01');
  const options = { redirect: 'error', signal: AbortSignal.timeout(10000) };
  const identity = await send(url, { ...options, headers: { 'X-IDENTITY-HEADER': IDENTITY_HEADER } });
  if (!identity.ok) throw new Error(`Identity HTTP ${identity.status}`);
  const token = (await identity.json()).access_token;
  if (!token) throw new Error('Missing managed identity token');
  const result = await send(`${ORDER_QUEUE_URL}/messages`, {
    ...options, method: 'POST',
    headers: {
      Authorization: `Bearer ${token}`, 'x-ms-version': '2023-11-03',
      'x-ms-date': new Date().toUTCString(), 'Content-Type': 'application/xml'
    },
    body: `<QueueMessage><MessageText>${requestId}</MessageText></QueueMessage>`
  });
  if (result.status !== 201) throw new Error(`Queue HTTP ${result.status}`);
  await result.body?.cancel();
}

function createStore(budgetMs, fulfilment = null) {
  if (!Number.isInteger(budgetMs) || budgetMs < 1 || budgetMs > 10000) {
    throw new Error('CHECKOUT_TIMEOUT_MS must be an integer from 1 to 10000');
  }
  let nextOrder = 0;
  return http.createServer(async (req, res) => {
    res.setHeader('Cache-Control', 'no-store');
    const path = req.url.split('?')[0];
    if (path === '/api/fulfilment' && fulfilment) {
      res.setHeader('Content-Type', 'application/json');
      if (req.method !== 'POST') return res.writeHead(405, { Allow: 'POST' }).end();
      if (!fulfilment.code || req.headers['x-lab-code'] !== fulfilment.code) {
        return res.writeHead(403).end(JSON.stringify({ result: 'Check the lab code.' }));
      }
      if (Date.now() < nextOrder) {
        return res.writeHead(429).end(JSON.stringify({ result: 'Wait five seconds before another order.' }));
      }
      nextOrder = Date.now() + 5000;
      const requestId = randomUUID();
      const utc = new Date().toISOString();
      const quoteMs = routes.get('/api/checkout/standard');
      let result;
      try {
        await delay(quoteMs, undefined, { signal: AbortSignal.timeout(budgetMs) });
        await fulfilment.enqueue(requestId);
        res.statusCode = 202;
        result = 'accepted';
      } catch (error) {
        res.statusCode = 503;
        result = 'unconfirmed';
        console.error(requestId, error.name, error.message);
      }
      console.log(JSON.stringify({ utc, requestId, path, status: res.statusCode, result, quoteMs, budgetMs }));
      return res.end(JSON.stringify({ utc, requestId, result }));
    }
    if (req.method !== 'GET') {
      res.writeHead(405, { Allow: 'GET' }).end();
      return;
    }
    if (path === '/') {
      res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' }).end(page);
      return;
    }
    res.setHeader('Content-Type', 'application/json');
    if (path === '/health') {
      res.end(JSON.stringify({ status: 'healthy', service: 'checkout-lab', fulfilment: !!fulfilment }));
      return;
    }
    if (!routes.has(path)) {
      res.writeHead(404).end(JSON.stringify({ error: 'Unknown route' }));
      return;
    }

    const requestId = randomUUID();
    const start = performance.now();
    const quoteMs = routes.get(path);
    let result = 'confirmed';
    try {
      // A deterministic local shipping quote keeps the workshop independent of external APIs.
      await delay(quoteMs, undefined, { signal: AbortSignal.timeout(budgetMs) });
    } catch (error) {
      if (error.name === 'AbortError') {
        result = 'quote_timeout';
        res.statusCode = 504;
      } else {
        console.error(requestId, error.message);
        result = 'quote_error';
        res.statusCode = 500;
      }
    }
    const elapsedMs = Math.round(performance.now() - start);
    const utc = new Date().toISOString();
    console.log(JSON.stringify({ utc, requestId, path, result, status: res.statusCode,
      elapsedMs, quoteMs, budgetMs }));
    res.end(JSON.stringify({ utc, requestId, result, elapsedMs }));
  });
}

if (require.main === module) {
  const code = process.env.FULFILMENT_CODE;
  const fulfilment = process.env.ORDER_QUEUE_URL && code?.length >= 16 ? { code, enqueue: sendOrder } : null;
  const store = createStore(Number(process.env.CHECKOUT_TIMEOUT_MS ?? 1200), fulfilment);
  store.listen(Number(process.env.PORT ?? 8080), '0.0.0.0');
}

module.exports = { createStore, sendOrder };
