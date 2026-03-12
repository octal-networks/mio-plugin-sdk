# Platform Compatibility Guide

**Copyright (c) 2026 Octal Networks, Inc. All rights reserved.**
**Author:** Robert Saunders (AI-assisted)
**Date Created:** 2026-03-11
**Version:** 2.0.0
**Confidentiality:** Public — Open Source

## Revision History

| Version | Date | Author | Description |
|---|---|---|---|
| 2.0.0 | 2026-03-11 | Robert Saunders | Initial creation |

---

## Overview

The MIO ecosystem runs on desktop (Linux, macOS, Windows) and mobile (iOS, Android). Not all plugins work on all platforms — specifically, **script-based plugins cannot run on iOS or Android** because mobile operating systems do not support spawning subprocesses.

This guide explains the platform model, how compatibility is computed, and the "Dart imperative" for mobile-ready plugins.

## Platform Identifiers

| Identifier | Description |
|---|---|
| `linux` | Linux (x64, arm64) |
| `macos` | macOS (Apple Silicon, Intel) |
| `windows` | Windows (x64) |
| `ios` | iOS (iPhone, iPad) |
| `android` | Android (phones, tablets) |

### Platform Groups

| Group | Expands To |
|---|---|
| `all` | linux, macos, windows, ios, android |
| `desktop` | linux, macos, windows |
| `mobile` | ios, android |

## Runtime-to-Platform Matrix

| Runtime Type | Default Platforms | Reason |
|---|---|---|
| `dart` | `all` | Compiled Dart runs everywhere Flutter runs |
| `http` | `all` | HTTP calls work on all platforms |
| `script:python` | `desktop` | Requires Python interpreter subprocess |
| `script:node` | `desktop` | Requires Node.js interpreter subprocess |
| `script:bash` | `desktop` | Requires Bash shell subprocess |

## The Dart Imperative

For a plugin to work on iOS and Android, it **must** use either the `dart` or `http` runtime type:

- **`dart`**: The plugin is compiled Dart code that runs in-process. This is the gold standard for mobile compatibility — no external dependencies, no subprocesses, maximum performance.
- **`http`**: The plugin calls an external HTTP API. This works on mobile because HTTP requests are universally supported, but requires network connectivity and an external service.

**Script runtimes (`script:python`, `script:node`, `script:bash`) are desktop-only.** iOS and Android do not allow spawning arbitrary subprocesses.

### Migration Path

The recommended path for making a plugin mobile-compatible:

1. **Start with script** — Prototype quickly in Python or Node.js
2. **Test with the harness** — Validate behavior in mock and live modes
3. **Port to Dart** — Rewrite the core logic in Dart for mobile compatibility
4. **Update the manifest** — Change `runtime.type` from `script:*` to `dart`

This is the "migration funnel" — start flexible, harden for production.

## How Platform Compatibility Propagates

### Plugin Level

Plugins declare platforms explicitly or have them inferred from runtime:

```json
{
  "id": "brave-search",
  "runtime": { "type": "http" },
  "platforms": ["all"]
}
```

If `platforms` is omitted, it's inferred from the runtime type using the matrix above.

### Skill Level

A skill's effective platforms are the **intersection** of all its required plugins:

```
skill.platforms = plugin₁.platforms ∩ plugin₂.platforms ∩ ...
```

Example:
- `brave-search` → `all` → {linux, macos, windows, ios, android}
- `shell-exec` → `desktop` → {linux, macos, windows}
- Skill requiring both → {linux, macos, windows} = `desktop`

### Template Level

A template's effective platforms are the **intersection** of all its required skills:

```
template.platforms = skill₁.platforms ∩ skill₂.platforms ∩ ...
```

### Explicit Override

Any level can explicitly declare `platforms` to narrow (but not widen) compatibility:

```json
{
  "id": "linux-admin",
  "platforms": ["linux"],
  "plugins": {
    "required": ["shell-exec"]
  }
}
```

Even though `shell-exec` supports all desktop platforms, this skill explicitly restricts itself to Linux.

## UI Badges

The AAW and developer portal display platform badges on catalog items:

| Badge | Meaning |
|---|---|
| `ALL` | Works on all platforms |
| `DESKTOP` | Linux + macOS + Windows only |
| `MOBILE` | iOS + Android only |
| Individual badges | Specific platform restrictions |

## Best Practices

1. **Prefer Dart runtime** for production plugins — maximum compatibility
2. **Use HTTP runtime** when calling external APIs — works everywhere
3. **Use script runtime** for prototyping — fast development, desktop-only
4. **Always test on target platforms** before publishing
5. **Document platform requirements** in your SKILL.md or plugin description
6. **Don't assume subprocess availability** — iOS/Android will reject script plugins at install time
