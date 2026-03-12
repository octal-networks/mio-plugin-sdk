# Plugin Manifest Specification

**Copyright (c) 2026 Octal Networks, Inc. All rights reserved.**
**Author:** Robert Saunders
**Date Created:** 2026-03-12
**Version:** 2.0.0
**Confidentiality:** Public — Open Source SDK

## Revision History

| Version | Date | Author | Description |
|---|---|---|---|
| 1.0.0 | 2026-03-12 | Robert Saunders | Initial creation |
| 2.0.0 | 2026-03-11 | Robert Saunders | Add platforms field, link to ecosystem docs |

## Overview

Every MIO plugin is defined by a `plugin.json` manifest file. This file declares the plugin's identity, runtime configuration, AVP dictionary, platform compatibility, and optional test specification.

## File Location

```
my-plugin/
  plugin.json        ← manifest
  main.py            ← entry point (for script plugins)
```

MIO discovers plugins by scanning the plugin directory for subdirectories containing a `plugin.json` file.

## Complete Schema

```json
{
  "id": "my-plugin",
  "name": "My Plugin",
  "version": "1.0.0",
  "vendor": "Acme Corp",
  "kind": "service",
  "description": "A brief description of what this plugin does",
  "runtime": {
    "type": "script:python",
    "entry": "main.py",
    "command": "python3",
    "health_endpoint": "/health"
  },
  "dictionary": {
    "config": [ ... ],
    "input": [ ... ],
    "output": [ ... ]
  },
  "test": {
    "input": { "query": "test" },
    "expect": { "ok": true }
  },
  "setup_guide": "1. Get an API key from https://example.com\n2. Enter it in the config dialog"
}
```

## Field Reference

### Top-Level Fields

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `id` | string | Yes | Unique plugin identifier (kebab-case, e.g., `brave-search`) |
| `name` | string | Yes | Human-readable name |
| `version` | string | No | Semver version (default: `1.0.0`) |
| `vendor` | string | No | Plugin author or organization |
| `kind` | string | No | Plugin category: `service`, `channel`, or `tool` (default: `service`) |
| `platforms` | string[] | No | Platform compatibility — see below |
| `description` | string | No | Brief description for UI display |
| `runtime` | object | Yes | How the plugin is executed (see below) |
| `dictionary` | object | Yes | AVP dictionary (see AVP_DICTIONARY_SPEC.md) |
| `test` | object | No | Test specification for connectivity testing |
| `setup_guide` | string | No | Multi-line setup instructions shown in the config dialog |

### Platform Compatibility

The `platforms` field declares which platforms the plugin supports. Valid values:

| Value | Expands To |
|---|---|
| `all` | linux, macos, windows, ios, android |
| `desktop` | linux, macos, windows |
| `mobile` | ios, android |
| `linux`, `macos`, `windows`, `ios`, `android` | Individual platforms |

If omitted, platforms are auto-inferred from the runtime type:
- `dart` or `http` → `all`
- `script:*` → `desktop`

See [PLATFORM_GUIDE.md](PLATFORM_GUIDE.md) for the full platform compatibility model.

### Plugin Kinds

| Kind | Description |
|------|-------------|
| `service` | External API integration (Brave Search, Gmail, etc.) |
| `channel` | Communication channel (Telegram, Discord, etc.) |
| `tool` | Utility tool (shell exec, web fetch, etc.) |

### Runtime Configuration

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `type` | string | Yes | Runtime type (see table below) |
| `entry` | string | Yes* | Entry point path or URL |
| `command` | string | No | Override interpreter command |
| `health_endpoint` | string | No | Health check path for HTTP plugins |

### Runtime Types

| Type | Entry | Description |
|------|-------|-------------|
| `dart` | — | Compiled into the MIO binary (built-in only) |
| `script:python` | `main.py` | Python script via JSON-RPC stdin/stdout |
| `script:node` | `index.js` | Node.js script via JSON-RPC stdin/stdout |
| `script:bash` | `run.sh` | Bash script via JSON-RPC stdin/stdout |
| `http` | `http://localhost:9090` | External HTTP service |

### Test Specification

The test spec defines a smoke test that MIO runs when the user clicks "Test" in the config dialog.

| Field | Type | Description |
|-------|------|-------------|
| `input` | object | Input parameters to pass to the plugin |
| `expect.ok` | boolean | Expected `ok` value in the result |

```json
{
  "test": {
    "input": {
      "query": "hello world"
    },
    "expect": {
      "ok": true
    }
  }
}
```

## ID Conventions

- Use kebab-case: `brave-search`, not `braveSearch` or `brave_search`
- Prefix with your organization for third-party plugins: `acme-weather`
- Built-in plugins use short names: `telegram`, `discord`, `gmail`

## Version Conventions

Follow Semantic Versioning (semver):

- `1.0.0` — initial release
- `1.1.0` — new features, backward compatible
- `2.0.0` — breaking changes to dictionary or behavior

## Complete Example

```json
{
  "id": "weather-lookup",
  "name": "Weather Lookup",
  "version": "1.0.0",
  "vendor": "Acme Corp",
  "kind": "service",
  "description": "Look up current weather conditions by city name",
  "runtime": {
    "type": "script:python",
    "entry": "weather.py"
  },
  "dictionary": {
    "config": [
      {
        "name": "api_key",
        "type": "secret",
        "required": true,
        "label": "OpenWeather API Key",
        "hint": "abc123...",
        "inject_as": "X-API-Key"
      }
    ],
    "input": [
      {
        "name": "city",
        "type": "string",
        "required": true,
        "label": "City Name",
        "hint": "San Francisco",
        "description": "City name to look up weather for"
      },
      {
        "name": "units",
        "type": "enum",
        "required": false,
        "label": "Temperature Units",
        "default": "metric",
        "enum_values": ["metric", "imperial", "kelvin"]
      }
    ],
    "output": [
      {
        "name": "temperature",
        "type": "integer",
        "label": "Temperature",
        "description": "Current temperature in the requested units"
      },
      {
        "name": "condition",
        "type": "string",
        "label": "Condition",
        "description": "Weather condition (e.g., 'Sunny', 'Rain')"
      }
    ]
  },
  "test": {
    "input": { "city": "London" },
    "expect": { "ok": true }
  },
  "setup_guide": "1. Sign up at https://openweathermap.org/api\n2. Copy your API key\n3. Enter it in the config dialog above"
}
```
