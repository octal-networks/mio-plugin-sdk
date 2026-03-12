# MIO Plugin SDK

The official SDK for building plugins, skills, and agent templates for the [MIO Orchestration Platform](https://aiagentworkbench.com/developers).

## What is MIO?

MIO (MicroKernel I/O) is an AI agent orchestration platform by [Octal Networks](https://aiagentworkbench.com). It manages multi-agent teams, routes inference through Smart Router, and provides a plugin system for extending agent capabilities.

## Ecosystem Overview

```
Agent Templates  →  Skills  →  Plugins
  (agent.json)    (skill.json)  (plugin.json)
  (SOUL.md)       (SKILL.md)
  (BOOT.md)
```

- **Plugins** provide individual tools (web search, file I/O, shell commands)
- **Skills** bundle plugins with training instructions (SKILL.md)
- **Agent Templates** define complete personas with skills, personality, and defaults

## Quick Start

### Install the SDK

```bash
dart pub global activate mio_plugin_sdk
```

### Create a Plugin

```bash
mkdir my-plugin && cd my-plugin
```

Create `plugin.json`:

```json
{
  "id": "my-plugin",
  "name": "My Plugin",
  "version": "1.0.0",
  "runtime": {
    "type": "dart",
    "entry": "lib/my_plugin.dart"
  },
  "tools": [
    {
      "name": "hello",
      "description": "Say hello",
      "parameters": {
        "name": { "type": "string", "required": true }
      }
    }
  ]
}
```

### Validate

```bash
mio_test --validate plugin.json
mio_test --validate-skill skill.json
mio_test --validate-agent agent.json
```

### Test

```bash
mio_test --run path/to/plugin/
```

## Supported Runtimes

| Runtime | Languages | Platforms | IPC |
|---|---|---|---|
| `dart` | Dart | All (desktop + mobile) | In-process |
| `script` | Node.js, Python, any | Desktop only | JSON-RPC over stdio |
| `http` | Any | All (desktop + mobile) | HTTP requests |

## Platform Compatibility

MIO runs on Linux, macOS, Windows, iOS, and Android. Plugin platform support depends on the runtime:

- **Dart** and **HTTP** plugins run everywhere (including iOS/Android)
- **Script** plugins require subprocess spawning (desktop only)

See [PLATFORM_GUIDE.md](docs/PLATFORM_GUIDE.md) for details.

## Documentation

- [Getting Started](docs/GETTING_STARTED.md)
- [Plugin Manifest Spec](docs/PLUGIN_MANIFEST_SPEC.md)
- [Skill Manifest Spec](docs/SKILL_MANIFEST_SPEC.md)
- [Agent Template Spec](docs/AGENT_TEMPLATE_SPEC.md)
- [Platform Guide](docs/PLATFORM_GUIDE.md)

## Examples

- [Dart Plugin](examples/dart/) — In-process Dart plugin
- [Node.js Plugin](examples/node/) — TypeScript/Node.js via JSON-RPC
- [Python Plugin](examples/python/) — Python via JSON-RPC
- [Web Research Skill](examples/skills/web-research/) — Skill with plugin dependencies
- [Research Assistant Agent](examples/agents/research-assistant/) — Full agent template

## Contributing

1. Fork this repository
2. Create a feature branch
3. Write tests for your changes
4. Submit a pull request

See [CONTRIBUTING.md](CONTRIBUTING.md) for detailed guidelines.

## License

MIT License — see [LICENSE](LICENSE) for details.

## Links

- [Developer Portal](https://aiagentworkbench.com/developers)
- [Plugin Catalog](https://github.com/octal-networks/mio-plugins)
- [Skills Catalog](https://github.com/octal-networks/mio-skills)
- [Agent Templates](https://github.com/octal-networks/agent-templates)
