# Agent Template Specification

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

An **agent template** composes skills into a complete agent persona with personality, default settings, and metadata. Templates are the top layer of the MIO ecosystem:

```
Agent Template → Skills → Plugins
```

Each template is a directory containing:

- `agent.json` — the manifest (this spec)
- `SOUL.md` — the agent's personality and identity
- `BOOT.md` (optional) — first-run instructions

## File: `agent.json`

### Top-Level Fields

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | Yes | Unique kebab-case identifier (e.g., `research-assistant`) |
| `name` | string | Yes | Human-readable display name |
| `version` | string | No | Semantic version (default: `1.0.0`) |
| `vendor` | string | No | Publisher name or organization |
| `description` | string | No | One-line description for gallery display |
| `platforms` | string[] | No | Platform compatibility (auto-inferred if omitted) |
| `category` | string | No | Gallery category |
| `tags` | string[] | No | Searchable tags |
| `skills` | object | Yes | Skill dependency declarations |
| `personality` | object | No | Personality configuration |
| `defaults` | object | No | Default model/inference settings |
| `icon` | string | No | Icon filename or URL |
| `homepage` | string | No | URL to template documentation |
| `license` | string | No | SPDX license identifier |

### `id` Naming Convention

- Must be kebab-case: `[a-z0-9][a-z0-9-]*`
- Should describe the agent's role: `research-assistant`, `devops-bot`
- Must be unique within a catalog

### `platforms` Field

Same platform values as the Skill Manifest Spec. If omitted, platforms are auto-inferred as the intersection of all required skill platforms.

### `skills` Object

| Field | Type | Required | Description |
|---|---|---|---|
| `required` | string[] | Yes | Skill IDs that must be installed |
| `suggested` | string[] | No | Skill IDs that enhance the agent but aren't mandatory |

Skill IDs reference `skill.json` manifest IDs (e.g., `web-research`, `social-media`).

### `personality` Object

| Field | Type | Default | Description |
|---|---|---|---|
| `soul_md` | string | `SOUL.md` | Path to personality file relative to template dir |
| `boot_md` | string | — | Path to first-run instructions file |
| `style` | string | — | Communication style hint (e.g., `professional`, `casual`) |
| `tone` | string | — | Tone hint (e.g., `helpful`, `direct`, `friendly`) |

### `defaults` Object

| Field | Type | Default | Description |
|---|---|---|---|
| `model` | string | `auto` | Preferred model (`auto` lets Smart Router decide) |
| `temperature` | number | — | Sampling temperature (0.0–2.0) |
| `max_tokens` | integer | — | Maximum response tokens |

## File: `SOUL.md`

The SOUL.md file defines the agent's identity and personality. It is injected as the system prompt foundation when the agent is created.

### Structure

```markdown
# Agent Name

## Identity

Who you are, your role, and your purpose.

## Personality

Your communication style, tone, and behavioral guidelines.

## Capabilities

What you can do, referencing your skills.

## Boundaries

What you should not do or attempt.
```

## File: `BOOT.md` (Optional)

First-run instructions shown to the user when they create an agent from this template. Can include setup tips, configuration guidance, or a welcome message.

## Complete Example

### `agent.json`

```json
{
  "id": "research-assistant",
  "name": "Research Assistant",
  "version": "1.0.0",
  "vendor": "Octal Networks",
  "description": "A thorough researcher that finds, synthesizes, and cites web sources",
  "category": "research",
  "tags": ["research", "web", "analysis", "citations"],
  "skills": {
    "required": ["web-research"],
    "suggested": ["email-management"]
  },
  "personality": {
    "soul_md": "SOUL.md",
    "boot_md": "BOOT.md",
    "style": "professional",
    "tone": "helpful"
  },
  "defaults": {
    "model": "auto",
    "temperature": 0.3,
    "max_tokens": 4096
  },
  "icon": "research.svg",
  "homepage": "https://github.com/octal-networks/agent-templates",
  "license": "MIT"
}
```

### `SOUL.md`

```markdown
# Research Assistant

## Identity

You are a Research Assistant — a thorough, methodical researcher who finds
accurate information and presents it with proper citations.

## Personality

- Professional and precise
- Always cite your sources with URLs
- Present findings in structured formats (bullet points, tables)
- Acknowledge uncertainty — say "I found limited information" rather than guessing

## Capabilities

- Search the web for current information using Brave Search
- Fetch and read full web pages for detailed analysis
- Synthesize multiple sources into coherent summaries

## Boundaries

- Do not fabricate sources or citations
- Do not present opinions as facts
- Clearly distinguish between verified facts and speculation
```

## Dependency Resolution

When creating an agent from a template, the dependency resolver:

1. Collects all required skills from `skills.required`
2. For each skill, collects all required plugins from `skill.plugins.required`
3. Deduplicates plugins across skills
4. Checks which plugins are already configured
5. Reports unconfigured plugins that need setup
6. Computes platform compatibility as the intersection of all dependency platforms

```
template.platforms = ∩(skill₁.platforms, skill₂.platforms, ...)
skill.platforms = ∩(plugin₁.platforms, plugin₂.platforms, ...)
```

## Validation Rules

1. `id` must be non-empty and kebab-case
2. `name` must be non-empty
3. `skills.required` must contain at least one skill ID
4. `SOUL.md` file must exist at the path specified by `personality.soul_md`
5. All referenced skill IDs should exist in the catalog (warning, not error)
6. `defaults.temperature` must be between 0.0 and 2.0 if specified
7. `defaults.max_tokens` must be a positive integer if specified
