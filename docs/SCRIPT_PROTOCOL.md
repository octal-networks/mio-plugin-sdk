# Script Plugin JSON-RPC Protocol

**Copyright (c) 2026 Octal Networks, Inc. All rights reserved.**
**Author:** Robert Saunders
**Date Created:** 2026-03-12
**Version:** 1.0.0
**Confidentiality:** Public — Open Source SDK

## Overview

Script-based plugins (Python, Node.js, Bash) communicate with MIO through a JSON-RPC 2.0 protocol over stdin/stdout. MIO spawns the script as a subprocess, sends requests via stdin, and reads responses from stdout.

This design ensures that **API keys and secrets never leave the MIO process**. Scripts request external API calls through the `proxy_request` mechanism, and MIO injects decrypted credentials into the HTTP headers before making the call.

## Lifecycle

```
MIO                          Script
 │                              │
 │──── spawn process ──────────>│
 │                              │
 │──── {"method":"execute"} ──>│  (stdin)
 │                              │
 │<── {"method":"proxy_request"}│  (stdout, optional)
 │                              │
 │──── proxy response ────────>│  (stdin)
 │                              │
 │<── {"result": {...}} ───────│  (stdout)
 │                              │
 │──── kill process ───────────>│
```

## Message Format

All messages are single-line JSON objects (one per line, terminated by `\n`).

### Execute Request (MIO → Script)

```json
{
  "jsonrpc": "2.0",
  "id": 1,
  "method": "execute",
  "params": {
    "query": "weather in London",
    "count": 5
  }
}
```

The `params` object contains the validated input AVPs from the dictionary.

### Execute Response (Script → MIO)

```json
{
  "jsonrpc": "2.0",
  "id": 1,
  "result": {
    "ok": true,
    "data": {
      "results": [...],
      "total_count": 42
    }
  }
}
```

### Error Response (Script → MIO)

```json
{
  "jsonrpc": "2.0",
  "id": 1,
  "error": {
    "code": -32000,
    "message": "Failed to fetch results: connection timeout"
  }
}
```

## Proxy Request — Secure Secret Injection

When a script needs to call an external API that requires authentication, it sends a `proxy_request` instead of making the HTTP call directly. MIO decrypts the secret from the encrypted key store and injects it into the request headers.

### Proxy Request (Script → MIO)

```json
{
  "jsonrpc": "2.0",
  "id": 2,
  "method": "proxy_request",
  "params": {
    "url": "https://api.brave.com/res/v1/web/search?q=hello",
    "method": "GET",
    "headers": {
      "Accept": "application/json"
    },
    "body": null,
    "inject_secret": "api_key",
    "inject_header": "X-Subscription-Token"
  }
}
```

### Proxy Request Fields

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `url` | string | Yes | Full URL to call |
| `method` | string | No | HTTP method (default: `GET`) |
| `headers` | object | No | Additional HTTP headers |
| `body` | string | No | Request body (for POST/PUT) |
| `inject_secret` | string | No | Config attribute name to decrypt and inject |
| `inject_header` | string | No | Header name for the secret (default: from `inject_as` in dictionary, or `Authorization`) |

### Proxy Response (MIO → Script)

```json
{
  "jsonrpc": "2.0",
  "id": 2,
  "result": {
    "status": 200,
    "headers": {},
    "body": "{\"web\":{\"results\":[...]}}"
  }
}
```

### Proxy Error (MIO → Script)

```json
{
  "jsonrpc": "2.0",
  "id": 2,
  "error": {
    "code": -32001,
    "message": "Secret \"api_key\" not found in key store for plugin \"brave-search\""
  }
}
```

## Security Model

1. **Secrets are never passed to scripts.** The `execute` params contain only input AVPs, never config secrets.
2. **Scripts request HTTP calls via proxy_request.** MIO makes the actual HTTP call with injected credentials.
3. **The inject_as field controls header placement.** Each secret attribute in the dictionary specifies which HTTP header it maps to.
4. **Response bodies are truncated at 50KB** to prevent memory exhaustion from malicious or oversized responses.
5. **Scripts have a 30-second timeout.** If the script doesn't respond within 30 seconds, MIO kills the process.

## Error Codes

| Code | Meaning |
|------|---------|
| `-32000` | General proxy request failure |
| `-32001` | Secret not found in key store |
| `-32600` | Invalid JSON-RPC request |
| `-32601` | Method not found |
| `-32602` | Invalid params |

## Implementation Notes

### Python

```python
import sys
import json

def main():
    for line in sys.stdin:
        msg = json.loads(line.strip())
        if msg.get("method") == "execute":
            params = msg.get("params", {})
            # Process the request...
            result = {"ok": True, "data": {"message": "Hello"}}
            response = {"jsonrpc": "2.0", "id": msg["id"], "result": result}
            print(json.dumps(response), flush=True)
            break

if __name__ == "__main__":
    main()
```

### Node.js

```javascript
const readline = require('readline');
const rl = readline.createInterface({ input: process.stdin });

rl.on('line', (line) => {
  const msg = JSON.parse(line);
  if (msg.method === 'execute') {
    const result = { ok: true, data: { message: 'Hello' } };
    console.log(JSON.stringify({ jsonrpc: '2.0', id: msg.id, result }));
    rl.close();
  }
});
```

### Multiple Proxy Requests

A script can make multiple `proxy_request` calls before returning its final result. Each call gets a unique `id`:

```
Script → MIO: proxy_request (id: 2)
MIO → Script: proxy response (id: 2)
Script → MIO: proxy_request (id: 3)
MIO → Script: proxy response (id: 3)
Script → MIO: final result (id: 1)
```

## Debugging

- **stderr** is captured by MIO and logged as warnings. Use stderr for debug output.
- **stdout** must contain only valid JSON-RPC messages. Any non-JSON output on stdout will cause parse errors.
- Check MIO logs for `script_parse_error` and `script_stderr` entries.
