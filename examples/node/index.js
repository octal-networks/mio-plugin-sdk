#!/usr/bin/env node
// Copyright (c) 2026 Octal Networks, Inc. All rights reserved.
// Author: Robert Saunders
// Version: 1.0.1
//
// Example MIO Plugin: URL Shortener (Node.js)
//
// Demonstrates the JSON-RPC stdin/stdout protocol with proxy_request
// for secure API token injection.

const readline = require('readline');

const rl = readline.createInterface({ input: process.stdin });

// Queue-based line reader: proxy responses and main messages share stdin,
// so we use a queue to ensure proxy_request responses are consumed by the
// caller that issued them, not by the main message loop.
const lineQueue = [];
const lineWaiters = [];

rl.on('line', (line) => {
  if (lineWaiters.length > 0) {
    const resolve = lineWaiters.shift();
    resolve(line);
  } else {
    lineQueue.push(line);
  }
});

function nextLine() {
  return new Promise((resolve) => {
    if (lineQueue.length > 0) {
      resolve(lineQueue.shift());
    } else {
      lineWaiters.push(resolve);
    }
  });
}

function send(msg) {
  process.stdout.write(JSON.stringify(msg) + '\n');
}

async function proxyPost(rpcId, url, body, secretName, secretHeader) {
  send({
    jsonrpc: '2.0',
    id: rpcId,
    method: 'proxy_request',
    params: {
      url,
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Accept: 'application/json',
      },
      body: JSON.stringify(body),
      inject_secret: secretName,
      inject_header: secretHeader || 'Authorization',
    },
  });

  const line = await nextLine();
  try {
    return JSON.parse(line);
  } catch {
    return { error: { message: 'Failed to parse MIO response' } };
  }
}

async function handleExecute(msg) {
  const params = msg.params || {};
  const url = params.url;
  const alias = params.alias || '';

  if (!url) {
    return { ok: false, data: {}, error: 'Missing required input: "url"' };
  }

  const requestBody = {
    url,
    domain: 'tinyurl.com',
  };
  if (alias) {
    requestBody.alias = alias;
  }

  const resp = await proxyPost(
    2,
    'https://api.tinyurl.com/create',
    requestBody,
    'api_token',
    'Authorization'
  );

  if (resp.error) {
    return {
      ok: false,
      data: {},
      error: resp.error.message || 'Proxy request failed',
    };
  }

  const result = resp.result || {};
  const status = result.status || 0;

  if (status !== 200) {
    return {
      ok: false,
      data: { http_status: status },
      error: `TinyURL API returned HTTP ${status}`,
    };
  }

  let body;
  try {
    body = JSON.parse(result.body || '{}');
  } catch {
    return { ok: false, data: {}, error: 'Failed to parse API response' };
  }

  const data = body.data || {};
  return {
    ok: true,
    data: {
      short_url: data.tiny_url || '',
      original_url: url,
    },
  };
}

process.stderr.write('URL Shortener plugin started\n');

async function main() {
  const line = await nextLine();
  let msg;
  try {
    msg = JSON.parse(line);
  } catch {
    process.stderr.write(`Invalid JSON: ${line.substring(0, 100)}\n`);
    rl.close();
    return;
  }

  const rpcId = msg.id || 1;

  if (msg.method === 'execute') {
    const result = await handleExecute(msg);
    send({ jsonrpc: '2.0', id: rpcId, result });
  } else {
    send({
      jsonrpc: '2.0',
      id: rpcId,
      error: { code: -32601, message: `Unknown method: ${msg.method}` },
    });
  }

  rl.close();
}

main();
