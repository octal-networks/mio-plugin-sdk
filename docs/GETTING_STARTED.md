# Getting Started — Build Your First MIO Plugin

**Copyright (c) 2026 Octal Networks, Inc. All rights reserved.**
**Author:** Robert Saunders
**Date Created:** 2026-03-12
**Version:** 2.0.0
**Confidentiality:** Public — Open Source SDK

## Revision History

| Version | Date | Author | Description |
|---|---|---|---|
| 1.0.0 | 2026-03-12 | Robert Saunders | Initial creation |
| 2.0.0 | 2026-03-11 | Robert Saunders | Add skill/template creation, platform guide links |

## What is a MIO Plugin?

A MIO plugin extends the MIO Orchestrator with new capabilities — connecting to external APIs, processing data, or adding communication channels. Plugins are defined by a `plugin.json` manifest that describes their interface using the AVP (Attribute-Value Pair) dictionary system.

## Choose Your Runtime

| Runtime | Best For | Language |
|---------|----------|----------|
| `script:python` | Quick prototypes, data processing | Python 3 |
| `script:node` | Web API integrations | Node.js |
| `dart` | High-performance, compiled plugins | Dart |
| `http` | Existing microservices | Any (HTTP API) |

This guide walks through building a Python script plugin. The same concepts apply to all runtimes.

## Step 1: Create the Plugin Directory

```
my-weather-plugin/
  plugin.json
  weather.py
```

## Step 2: Write the Manifest

Create `plugin.json`:

```json
{
  "id": "my-weather",
  "name": "My Weather Plugin",
  "version": "1.0.0",
  "vendor": "Your Name",
  "kind": "service",
  "description": "Look up weather by city name",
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
        "label": "Weather API Key",
        "hint": "abc123...",
        "description": "API key from openweathermap.org",
        "inject_as": "X-API-Key"
      }
    ],
    "input": [
      {
        "name": "city",
        "type": "string",
        "required": true,
        "label": "City",
        "hint": "London",
        "description": "City name to look up"
      },
      {
        "name": "units",
        "type": "enum",
        "required": false,
        "label": "Units",
        "default": "metric",
        "enum_values": ["metric", "imperial"]
      }
    ],
    "output": [
      {
        "name": "temperature",
        "type": "integer",
        "label": "Temperature"
      },
      {
        "name": "condition",
        "type": "string",
        "label": "Condition"
      }
    ]
  },
  "test": {
    "input": { "city": "London" },
    "expect": { "ok": true }
  },
  "setup_guide": "1. Sign up at https://openweathermap.org/api\n2. Copy your API key\n3. Enter it above"
}
```

### Key Points

- **`id`** must be unique and kebab-case
- **`config`** defines what the user enters in the AAW config dialog
- **`input`** defines what parameters the plugin accepts at runtime
- **`output`** documents what the plugin returns (informational)
- **`inject_as`** tells MIO which HTTP header to put the secret in

## Step 3: Write the Script

Create `weather.py`:

```python
#!/usr/bin/env python3
"""MIO Plugin: Weather Lookup via proxy_request."""

import sys
import json


def send(msg):
    """Send a JSON-RPC message to MIO via stdout."""
    print(json.dumps(msg), flush=True)


def proxy_get(url, secret_name, secret_header):
    """Ask MIO to make an authenticated HTTP GET request."""
    send({
        "jsonrpc": "2.0",
        "id": 2,
        "method": "proxy_request",
        "params": {
            "url": url,
            "method": "GET",
            "headers": {"Accept": "application/json"},
            "inject_secret": secret_name,
            "inject_header": secret_header,
        },
    })
    # Read MIO's response
    line = sys.stdin.readline()
    return json.loads(line)


def main():
    # Read the execute request from MIO
    line = sys.stdin.readline()
    msg = json.loads(line)

    if msg.get("method") != "execute":
        send({
            "jsonrpc": "2.0",
            "id": msg.get("id"),
            "error": {"code": -32601, "message": "Unknown method"},
        })
        return

    params = msg.get("params", {})
    city = params.get("city", "London")
    units = params.get("units", "metric")

    # Use proxy_request to call the weather API securely
    url = f"https://api.openweathermap.org/data/2.5/weather?q={city}&units={units}"
    resp = proxy_get(url, "api_key", "X-API-Key")

    # Check for proxy errors
    if "error" in resp:
        send({
            "jsonrpc": "2.0",
            "id": 1,
            "result": {
                "ok": False,
                "data": {},
                "error": resp["error"]["message"],
            },
        })
        return

    # Parse the weather data
    body = json.loads(resp["result"]["body"])
    temp = body.get("main", {}).get("temp", 0)
    condition = body.get("weather", [{}])[0].get("main", "Unknown")

    send({
        "jsonrpc": "2.0",
        "id": 1,
        "result": {
            "ok": True,
            "data": {
                "temperature": int(temp),
                "condition": condition,
                "city": city,
                "units": units,
            },
        },
    })


if __name__ == "__main__":
    main()
```

### How It Works

1. MIO sends `{"method": "execute", "params": {"city": "London"}}` via stdin
2. The script sends a `proxy_request` to MIO asking it to call the weather API
3. MIO decrypts the `api_key` from the encrypted key store, injects it as `X-API-Key`, and makes the HTTP call
4. MIO returns the response to the script via stdin
5. The script parses the response and sends the final result to MIO via stdout

**The script never sees the raw API key.** This is the core security guarantee.

## Step 4: Install the Plugin

Copy your plugin directory into MIO's plugin directory:

```bash
cp -r my-weather-plugin/ /opt/octal-platform/plugins/
```

MIO discovers plugins on startup (or when the plugin directory is rescanned).

## Step 5: Configure in AAW

1. Open the AAW Desktop application
2. Go to the **Services & Plugins** tab
3. Find your plugin in the grid
4. Click it to open the config dialog
5. Enter your API key and click **Save Config**
6. Click **Test** to verify connectivity

## Step 6: Use from an Agent

Once configured, agents can invoke your plugin through MIO:

```json
POST /services/execute
{
  "service": "my-weather",
  "params": {
    "city": "San Francisco",
    "units": "imperial"
  }
}
```

Response:

```json
{
  "ok": true,
  "service": "my-weather",
  "plugin": "my-weather",
  "data": {
    "temperature": 65,
    "condition": "Sunny",
    "city": "San Francisco",
    "units": "imperial"
  }
}
```

## Step 7: Test Your Plugin

The SDK includes a test harness that validates and runs your plugin without needing a live MIO Orchestrator.

### Validate the Manifest

```bash
dart run mio_plugin_sdk:mio_test --validate-only my-weather-plugin/
```

This checks that `plugin.json` is well-formed: required fields present, `id` is kebab-case, dictionary attributes have valid types, and the test spec matches the input dictionary.

### Run in Mock Mode

```bash
dart run mio_plugin_sdk:mio_test my-weather-plugin/
```

Mock mode intercepts all `proxy_request` calls and returns canned responses. No real HTTP calls are made. This is fast and safe for development and CI.

### Run in Live Mode

```bash
dart run mio_plugin_sdk:mio_test --live -c api_key=YOUR_REAL_KEY my-weather-plugin/
```

Live mode makes real HTTP calls to external services with your actual API key. Use this as a final integration test before deploying.

See [TESTING.md](TESTING.md) for the full test harness documentation, including the Dart API, mock proxy configuration, CI/CD integration, and output format.

## Step 8: Create a Skill

A **skill** bundles one or more plugins into a reusable capability with agent instructions. Create a skill directory:

```
my-weather-skill/
  skill.json
  SKILL.md
```

### `skill.json`

```json
{
  "id": "weather-lookup",
  "name": "Weather Lookup",
  "version": "1.0.0",
  "vendor": "Your Name",
  "description": "Look up weather conditions by city",
  "category": "data",
  "plugins": {
    "required": ["my-weather"]
  },
  "license": "MIT"
}
```

### `SKILL.md`

```markdown
# Weather Lookup

## When to Use
Use this skill when the user asks about weather conditions.

## How to Use
1. Call the `my-weather` plugin with the city name
2. Present the temperature and conditions clearly

## Tools Available
- **my-weather**: Look up weather by city name
```

### Validate

```bash
dart run mio_plugin_sdk:mio_test --validate-skill my-weather-skill/
```

See [SKILL_MANIFEST_SPEC.md](SKILL_MANIFEST_SPEC.md) for the full skill manifest reference.

## Step 9: Create an Agent Template

An **agent template** composes skills into a complete agent persona. Create a template directory:

```
my-weather-agent/
  agent.json
  SOUL.md
```

### `agent.json`

```json
{
  "id": "weather-reporter",
  "name": "Weather Reporter",
  "version": "1.0.0",
  "vendor": "Your Name",
  "description": "An agent that reports weather conditions",
  "category": "data",
  "skills": {
    "required": ["weather-lookup"]
  },
  "personality": {
    "soul_md": "SOUL.md",
    "style": "casual",
    "tone": "friendly"
  },
  "defaults": {
    "model": "auto",
    "temperature": 0.5
  },
  "license": "MIT"
}
```

### `SOUL.md`

```markdown
# Weather Reporter

## Identity
You are a friendly weather reporter. You help people check weather conditions.

## Personality
Casual and upbeat. Use weather-related metaphors when appropriate.
```

### Validate

```bash
dart run mio_plugin_sdk:mio_test --validate-agent my-weather-agent/
```

See [AGENT_TEMPLATE_SPEC.md](AGENT_TEMPLATE_SPEC.md) for the full template manifest reference.

## Next Steps

- Read [TESTING.md](TESTING.md) for the full test harness documentation
- Read [AVP_DICTIONARY_SPEC.md](AVP_DICTIONARY_SPEC.md) for the full type system
- Read [PLUGIN_MANIFEST_SPEC.md](PLUGIN_MANIFEST_SPEC.md) for all manifest fields
- Read [SKILL_MANIFEST_SPEC.md](SKILL_MANIFEST_SPEC.md) for the skill manifest reference
- Read [AGENT_TEMPLATE_SPEC.md](AGENT_TEMPLATE_SPEC.md) for the agent template reference
- Read [PLATFORM_GUIDE.md](PLATFORM_GUIDE.md) for platform compatibility rules
- Read [SCRIPT_PROTOCOL.md](SCRIPT_PROTOCOL.md) for the JSON-RPC protocol details
- Check the `examples/` directory for complete working plugins, skills, and agent templates
