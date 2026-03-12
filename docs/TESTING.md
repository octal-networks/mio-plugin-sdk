# Plugin Test Harness

**Copyright (c) 2026 Octal Networks, Inc. All rights reserved.**
**Author:** Robert Saunders
**Date Created:** 2026-03-12
**Version:** 1.0.0
**Confidentiality:** Public — Open Source SDK

## Revision History

| Version | Date | Author | Description |
|---|---|---|---|
| 1.0.0 | 2026-03-12 | Robert Saunders | Initial creation |

## Overview

The MIO Plugin SDK includes a test harness that validates and executes plugins without requiring a running MIO Orchestrator. It supports two modes:

| Mode | Network Calls | Speed | Use Case |
|------|--------------|-------|----------|
| **Mock** (default) | None — canned responses | Fast | Development, CI/CD |
| **Live** | Real HTTP to external APIs | Slower | Final integration testing |

## CLI Quick Start

The `mio_test` CLI tool validates and tests any plugin directory:

```bash
# Validate manifest only (no execution)
dart run mio_plugin_sdk:mio_test --validate-only examples/python

# Run full test suite in mock mode
dart run mio_plugin_sdk:mio_test examples/python

# Run in live mode with real API key
dart run mio_plugin_sdk:mio_test --live -c api_key=sk-xxx examples/python

# Load config from file, output JSON
dart run mio_plugin_sdk:mio_test --live --config-file test-config.json --json examples/python
```

### CLI Options

| Option | Description |
|--------|-------------|
| `--mock` | Mock mode (default) — proxy_request calls return canned responses |
| `--live` | Live mode — proxy_request calls make real HTTP calls |
| `--validate-only` | Only validate the manifest structure, don't execute |
| `-c, --config key=val` | Provide a config value (repeat for multiple keys) |
| `--config-file <path>` | Load config from a JSON file |
| `-v, --verbose` | Show detailed debug output |
| `--json` | Output results as JSON (for CI pipelines) |

### Exit Codes

| Code | Meaning |
|------|---------|
| 0 | All tests passed |
| 1 | One or more tests failed |

## What Gets Tested

The harness runs five checks in order:

1. **Manifest Validation** — Checks that `plugin.json` is well-formed: required fields present, `id` is kebab-case, dictionary attributes have valid types, enum attributes have values, test spec inputs match the dictionary.

2. **Config Validation** — Validates the provided config values against the dictionary's `config` section: required fields present, types correct, enum values valid.

3. **Test Spec Execution** — If the manifest includes a `test` section, executes the plugin with the test spec's input and checks the result against `expect.ok`.

4. **Custom Input Execution** — If custom input is provided (Dart API only), executes with that input.

5. **Connection Test** — For Dart plugins, calls `testConnection()`. For script plugins, re-runs the test spec.

## Mock Mode — How It Works

In mock mode, the harness intercepts all `proxy_request` JSON-RPC calls from script plugins. Instead of making real HTTP calls, it returns canned responses that you configure:

```dart
final proxy = MockProxyHandler()
  ..whenUrl(
    contains: 'openweathermap.org',
    respond: MockProxyResponse.json({
      'main': {'temp': 22, 'humidity': 65},
      'weather': [{'main': 'Clear'}],
    }),
  );

final harness = PluginTestHarness.forScriptPlugin(
  'examples/python',
  proxyHandler: proxy,
);
```

### Default Behavior

If no matchers are registered, the `MockProxyHandler` returns `200 {}` for all proxy calls. This means script plugins that use `proxy_request` will get an empty success response — useful for verifying the plugin handles empty data gracefully.

### URL Matching

Register canned responses with `whenUrl()`:

```dart
proxy.whenUrl(contains: 'weather', respond: ...);       // URL contains substring
proxy.whenUrl(startsWith: 'https://api.', respond: ...); // URL starts with prefix
proxy.whenUrl(matches: RegExp(r'v\d+/'), respond: ...);  // URL matches regex
```

Matchers are checked in registration order. First match wins.

### Inspecting Calls

After execution, inspect what proxy calls the plugin made:

```dart
assert(proxy.hasCalls);
assert(proxy.callCount == 1);
assert(proxy.calledUrlContaining('openweathermap.org'));
assert(proxy.requestedSecret('api_key'));

// Full call details
final call = proxy.calls.first;
print(call.url);           // https://api.openweathermap.org/...
print(call.method);        // GET
print(call.injectSecret);  // api_key
print(call.injectHeader);  // X-API-Key
```

## Live Mode — Real API Testing

Live mode makes real HTTP calls to external services. Use this for final integration testing before deploying a plugin.

```bash
dart run mio_plugin_sdk:mio_test --live -c api_key=YOUR_REAL_KEY examples/python
```

In live mode:
- `proxy_request` calls are executed as real HTTP requests
- Secret config values are injected into the specified headers
- Real API responses are returned to the plugin
- Network errors, rate limits, and auth failures surface naturally

**Security note:** In live mode, config values (including API keys) are passed to the harness in memory. They are injected into HTTP headers exactly as MIO would do in production. The keys are never logged or written to disk by the harness.

## Dart API — Programmatic Testing

### Testing a Dart Plugin

```dart
import 'package:mio_plugin_sdk/mio_plugin_sdk.dart';

void main() async {
  final plugin = MyPlugin();
  final harness = PluginTestHarness.forDartPlugin(
    plugin,
    config: {'api_key': 'test-key-123'},
  );

  // Validate manifest
  final issues = harness.validateManifest();
  assert(issues.isEmpty, 'Manifest issues: $issues');

  // Execute with custom input
  final result = await harness.executeWith(
    input: {'query': 'test search'},
  );
  assert(result.passed, result.message);

  // Full test suite
  final report = await harness.runAll();
  print(report);
  assert(report.allPassed);
}
```

### Testing a Script Plugin

```dart
import 'package:mio_plugin_sdk/mio_plugin_sdk.dart';

void main() async {
  final proxy = MockProxyHandler()
    ..whenUrl(
      contains: 'api.example.com',
      respond: MockProxyResponse.json({'result': 'success'}),
    );

  final harness = PluginTestHarness.forScriptPlugin(
    'path/to/my-plugin',
    proxyHandler: proxy,
    config: {'api_key': 'mock-key'},
  );

  final report = await harness.runAll();
  print(report);

  // Verify proxy interactions
  assert(proxy.calledUrlContaining('api.example.com'));
  assert(proxy.requestedSecret('api_key'));
}
```

### Switching to Live Mode

```dart
final harness = PluginTestHarness.forScriptPlugin(
  'path/to/my-plugin',
  mode: TestMode.live,
  config: {'api_key': 'real-api-key-here'},
);

final report = await harness.runAll();
```

## Test Report Format

The harness produces a `TestReport` with structured results:

### Console Output

```
╔══════════════════════════════════════════════════╗
║  MIO Plugin Test Report                         ║
╠══════════════════════════════════════════════════╣
║  Plugin:  example-weather v1.0.0
║  Mode:    mock
║  Time:    2026-03-12T14:30:00.000Z
╠══════════════════════════════════════════════════╣
  [PASS] manifest_validation — Manifest is valid
  [PASS] config_validation — Config is valid (1 fields)
  [PASS] test_spec — Test spec passed (expected ok=true, got ok=true)
  [PASS] test_connection — Connection test passed
╠══════════════════════════════════════════════════╣
║  Result:  4/4 passed — ALL PASSED
╚══════════════════════════════════════════════════╝
```

### JSON Output (for CI)

```json
{
  "plugin_id": "example-weather",
  "plugin_version": "1.0.0",
  "mode": "mock",
  "timestamp": "2026-03-12T14:30:00.000Z",
  "summary": {
    "total": 4,
    "passed": 4,
    "failed": 0,
    "all_passed": true
  },
  "results": [
    {
      "name": "manifest_validation",
      "passed": true,
      "message": "Manifest is valid",
      "duration_ms": 0
    }
  ]
}
```

## CI/CD Integration

### GitHub Actions Example

```yaml
name: Plugin Tests
on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: dart-lang/setup-dart@v1
      - run: dart pub get
        working-directory: mio-plugin-sdk
      - name: Validate manifests
        run: |
          dart run mio_plugin_sdk:mio_test --validate-only examples/python
          dart run mio_plugin_sdk:mio_test --validate-only examples/node
          dart run mio_plugin_sdk:mio_test --validate-only examples/dart
        working-directory: mio-plugin-sdk
      - name: Run mock tests
        run: |
          dart run mio_plugin_sdk:mio_test --json examples/python > results-python.json
          dart run mio_plugin_sdk:mio_test --json examples/dart > results-dart.json
        working-directory: mio-plugin-sdk
```

## Output Validation

The harness checks plugin output against the dictionary's `output` section:

- **Missing expected output** — A required output attribute is not in the result data
- **Undocumented output field** — The result contains a field not defined in the dictionary

These are reported as warnings (not failures) since output documentation is advisory.

## Architecture

```
┌──────────────────────────────────────────────────┐
│                PluginTestHarness                  │
│                                                  │
│  ┌─────────────┐  ┌──────────────────────────┐  │
│  │  Manifest    │  │  Config/Input Validation  │  │
│  │  Validator   │  │  (AVP Dictionary)         │  │
│  └─────────────┘  └──────────────────────────┘  │
│                                                  │
│  ┌─────────────────────────────────────────────┐ │
│  │              Execution Engine                │ │
│  │                                             │ │
│  │  Dart Plugin ──→ MioPlugin.execute()        │ │
│  │                                             │ │
│  │  Script Plugin ──→ ScriptTestRunner         │ │
│  │                    ├─ spawn subprocess       │ │
│  │                    ├─ JSON-RPC stdin/stdout  │ │
│  │                    └─ proxy_request ──→ ?    │ │
│  └──────────────────────────────┬──────────────┘ │
│                                 │                │
│              ┌──────────────────┼───────────┐    │
│              │ mock mode        │ live mode  │    │
│              ▼                  ▼            │    │
│  ┌─────────────────┐  ┌───────────────────┐ │   │
│  │ MockProxyHandler │  │ Real HTTP Client  │ │   │
│  │ (canned resp.)   │  │ (secret inject)   │ │   │
│  └─────────────────┘  └───────────────────┘ │   │
│              └──────────────────┴───────────┘    │
│                                                  │
│  ┌─────────────────────────────────────────────┐ │
│  │              TestReport                      │ │
│  │  (console / JSON output)                     │ │
│  └─────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────┘
```
