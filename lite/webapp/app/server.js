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

function createStore(budgetMs) {
  if (!Number.isInteger(budgetMs) || budgetMs < 1 || budgetMs > 10000) {
    throw new Error('CHECKOUT_TIMEOUT_MS must be an integer from 1 to 10000');
  }
  return http.createServer(async (req, res) => {
    res.setHeader('Cache-Control', 'no-store');
    if (req.method !== 'GET') {
      res.writeHead(405, { Allow: 'GET' }).end();
      return;
    }
    const path = req.url.split('?')[0];
    if (path === '/') {
      res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' }).end(page);
      return;
    }
    res.setHeader('Content-Type', 'application/json');
    if (path === '/health') {
      res.end(JSON.stringify({ status: 'healthy', service: 'checkout-lab' }));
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
  const store = createStore(Number(process.env.CHECKOUT_TIMEOUT_MS ?? 1200));
  store.listen(Number(process.env.PORT ?? 8080), '0.0.0.0');
}

module.exports = { createStore };
