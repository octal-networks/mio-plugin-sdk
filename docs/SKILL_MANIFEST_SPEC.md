# Skill Manifest Specification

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

A **skill** packages one or more MIO plugins into a reusable capability with agent instructions and metadata. Skills are the middle layer of the MIO ecosystem:

```
Agent Template → Skills → Plugins
```

Each skill is a directory containing:

- `skill.json` — the manifest (this spec)
- `SKILL.md` — agent instructions for using the skill

## File: `skill.json`

### Top-Level Fields

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | Yes | Unique kebab-case identifier (e.g., `web-research`) |
| `name` | string | Yes | Human-readable display name |
| `version` | string | No | Semantic version (default: `1.0.0`) |
| `vendor` | string | No | Publisher name or organization |
| `description` | string | No | One-line description for catalog display |
| `platforms` | string[] | No | Platform compatibility (auto-inferred if omitted) |
| `category` | string | No | Catalog category (see below) |
| `tags` | string[] | No | Searchable tags |
| `plugins` | object | Yes | Plugin dependency declarations |
| `skill_md` | string | No | Path to SKILL.md relative to skill dir (default: `SKILL.md`) |
| `compatibility` | object | No | Cross-ecosystem compatibility flags |
| `icon` | string | No | Icon filename or URL |
| `homepage` | string | No | URL to skill documentation or repository |
| `license` | string | No | SPDX license identifier (e.g., `MIT`) |

### `id` Naming Convention

- Must be kebab-case: `[a-z0-9][a-z0-9-]*`
- Should be descriptive: `web-research`, `social-media`, `email-management`
- Must be unique within a catalog

### `platforms` Field

Valid values: `all`, `desktop`, `mobile`, `linux`, `macos`, `windows`, `ios`, `android`

Groups expand as follows:
- `all` → `linux`, `macos`, `windows`, `ios`, `android`
- `desktop` → `linux`, `macos`, `windows`
- `mobile` → `ios`, `android`

If omitted, platforms are auto-inferred as the intersection of all required plugin platforms. A skill that depends on a `script:python` plugin (desktop-only) will automatically be desktop-only.

### `plugins` Object

| Field | Type | Required | Description |
|---|---|---|---|
| `required` | string[] | Yes | Plugin IDs that must be installed and configured |
| `suggested` | string[] | No | Plugin IDs that enhance the skill but aren't mandatory |

Plugin IDs reference `plugin.json` manifest IDs (e.g., `brave-search`, `web-fetch`).

### `compatibility` Object

| Field | Type | Description |
|---|---|---|
| `agentskills` | boolean | Compatible with AgentSkills ecosystem |
| `openclaw` | boolean | Compatible with OpenClaw skill format |
| `mio` | string | Minimum MIO version required (e.g., `>=2.0.0`) |

### Categories

| Category | Description |
|---|---|
| `research` | Web search, data gathering, analysis |
| `communication` | Messaging, email, notifications |
| `development` | Code, DevOps, CI/CD |
| `productivity` | Task management, scheduling, notes |
| `data` | Database, analytics, reporting |
| `security` | Monitoring, scanning, compliance |
| `media` | Social media, content creation |
| `custom` | User-defined |

## File: `SKILL.md`

The SKILL.md file contains agent instructions in Markdown format. When a skill is added to an agent, the contents of SKILL.md are injected into the agent's system prompt.

### Structure

```markdown
# Skill Name

## When to Use

Describe when the agent should activate this skill.

## How to Use

Step-by-step instructions for the agent.

## Tools Available

List the plugin tools this skill provides access to.

## Examples

Example interactions showing the skill in action.
```

## Complete Example

### `skill.json`

```json
{
  "id": "web-research",
  "name": "Web Research",
  "version": "1.0.0",
  "vendor": "Octal Networks",
  "description": "Search the web and synthesize findings into structured reports",
  "category": "research",
  "tags": ["search", "web", "research", "synthesis"],
  "plugins": {
    "required": ["brave-search", "web-fetch"],
    "suggested": ["readability"]
  },
  "compatibility": {
    "mio": ">=2.0.0"
  },
  "icon": "search.svg",
  "homepage": "https://github.com/octal-networks/mio-skills",
  "license": "MIT"
}
```

### `SKILL.md`

```markdown
# Web Research

## When to Use

Use this skill when the user asks you to find information on the web,
research a topic, or gather data from online sources.

## How to Use

1. Use `brave-search` to find relevant pages for the query
2. Use `web-fetch` to retrieve the full content of promising results
3. Synthesize the findings into a clear, cited response

## Tools Available

- **brave-search**: Search the web using the Brave Search API
- **web-fetch**: Fetch and parse web page content

## Examples

User: "What are the latest developments in quantum computing?"
→ Search for recent quantum computing news, fetch top results, summarize.
```

## Validation Rules

1. `id` must be non-empty and kebab-case
2. `name` must be non-empty
3. `plugins.required` must contain at least one plugin ID
4. `category` must be a recognized value or empty
5. `SKILL.md` file must exist at the path specified by `skill_md`
6. All referenced plugin IDs should exist in the catalog (warning, not error)

## Platform Resolution

When a skill does not declare `platforms`, its effective platform support is computed as the intersection of all required plugin platforms:

```
skill platforms = ∩(plugin₁.platforms, plugin₂.platforms, ...)
```

Example:
- `brave-search` (http runtime) → platforms: `all`
- `shell-exec` (script:bash runtime) → platforms: `desktop`
- Skill requiring both → effective platforms: `desktop`
