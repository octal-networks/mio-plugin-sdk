# AVP Dictionary Specification

**Copyright (c) 2026 Octal Networks, Inc. All rights reserved.**
**Author:** Robert Saunders
**Date Created:** 2026-03-12
**Version:** 1.0.0
**Confidentiality:** Public — Open Source SDK

## Overview

The AVP (Attribute-Value Pair) dictionary is a RADIUS-inspired typed system for defining plugin configuration, input parameters, and output fields. Every MIO plugin declares its interface through an AVP dictionary embedded in its `plugin.json` manifest.

The dictionary serves three purposes:

1. **Configuration schema** — what credentials and settings the plugin needs
2. **Input contract** — what parameters the plugin accepts at execution time
3. **Output contract** — what fields the plugin returns in its result

## Type System

| Type | JSON Key | Dart Type | Description |
|------|----------|-----------|-------------|
| `string` | `"string"` | `String` | Free-form text |
| `integer` | `"integer"` | `int` | Whole number |
| `boolean` | `"boolean"` | `bool` | True/false |
| `url` | `"url"` | `String` | URL (validated format) |
| `json` | `"json"` | `String` | JSON object as string |
| `secret` | `"secret"` | `String` | Sensitive value (encrypted at rest, never displayed) |
| `enum` | `"enum"` | `String` | One of a fixed set of values |

### Type Aliases

The parser accepts these aliases for convenience:

- `"int"` → `integer`
- `"bool"` → `boolean`
- `"object"` → `json`
- `"password"` → `secret`

## Attribute Structure

Each attribute in the dictionary is defined as a JSON object:

```json
{
  "name": "api_key",
  "type": "secret",
  "required": true,
  "label": "API Key",
  "hint": "sk-...",
  "description": "Your Brave Search API key from https://brave.com/search/api/",
  "default": null,
  "enum_values": null,
  "security_category": "config",
  "inject_as": "X-Subscription-Token"
}
```

### Field Reference

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `name` | string | Yes | Machine-readable identifier (snake_case) |
| `type` | string | Yes | One of the AVP types above |
| `required` | boolean | No | Whether this attribute must be provided (default: false) |
| `label` | string | No | Human-readable label for UI display |
| `hint` | string | No | Placeholder text for input fields |
| `description` | string | No | Detailed explanation shown below the field |
| `default` | any | No | Default value applied when not provided |
| `enum_values` | string[] | No | Allowed values (required when type is `enum`) |
| `security_category` | string | No | `"config"` (default) or `"capability"` |
| `inject_as` | string | No | HTTP header name for secret injection via proxy_request |

## Dictionary Structure

The dictionary has three sections:

```json
{
  "dictionary": {
    "config": [ ... ],
    "input": [ ... ],
    "output": [ ... ]
  }
}
```

### Config Section

Attributes that define the plugin's persistent configuration (API keys, tokens, URLs). These are stored encrypted in the MIO key store and decrypted only in memory during execution.

**Security rule:** Attributes with `type: "secret"` are never returned to any API consumer. They are decrypted only inside the MIO process when making external API calls.

### Input Section

Parameters passed at execution time. MIO validates these against the dictionary before calling the plugin:

- Required fields must be present
- Enum values must match the allowed list
- Defaults are applied for missing optional fields

### Output Section

Documents what the plugin returns in its `PluginResult.data` map. This section is informational — MIO does not validate output, but the AAW client uses it to display API reference documentation.

## Validation Rules

### Input Validation (enforced)

1. All `required: true` input attributes must be present in the params
2. Enum attributes must have a value from `enum_values`
3. Missing optional attributes with defaults get the default applied

### Config Validation (enforced)

1. All `required: true` config attributes must be present
2. Enum attributes must have a value from `enum_values`
3. Integer attributes must parse as integers
4. Boolean attributes must be `true`/`false`

## Security Categories

| Category | Description | Behavior |
|----------|-------------|----------|
| `config` | Standard configuration | Stored encrypted, accessible to plugin |
| `capability` | Dangerous capability | Requires explicit user approval |

## Secret Injection (inject_as)

For script-based plugins that communicate via JSON-RPC, secrets are never passed directly. Instead, the script sends a `proxy_request` message, and MIO injects the decrypted secret into the specified HTTP header:

```json
{
  "name": "api_key",
  "type": "secret",
  "inject_as": "X-Subscription-Token"
}
```

When the script calls `proxy_request` with `inject_secret: "api_key"`, MIO decrypts the key and adds the header `X-Subscription-Token: <decrypted_value>` to the outgoing HTTP request. The script never sees the raw key.

If `inject_as` is not specified, the default header is `Authorization`.

## Real-World Example: Brave Search

```json
{
  "dictionary": {
    "config": [
      {
        "name": "api_key",
        "type": "secret",
        "required": true,
        "label": "API Key",
        "hint": "BSA...",
        "description": "Brave Search API subscription token",
        "inject_as": "X-Subscription-Token"
      }
    ],
    "input": [
      {
        "name": "query",
        "type": "string",
        "required": true,
        "label": "Search Query",
        "description": "The search terms to look up"
      },
      {
        "name": "count",
        "type": "integer",
        "required": false,
        "label": "Result Count",
        "default": 5,
        "description": "Number of results to return (1-20)"
      }
    ],
    "output": [
      {
        "name": "results",
        "type": "json",
        "label": "Search Results",
        "description": "Array of search result objects with title, url, and description"
      },
      {
        "name": "total_count",
        "type": "integer",
        "label": "Total Results",
        "description": "Total number of matching results"
      }
    ]
  }
}
```
