# Contributing to MIO Plugin SDK

Thank you for your interest in contributing to the MIO Plugin SDK! This document provides guidelines for contributing.

## Getting Started

1. Fork the repository
2. Clone your fork: `git clone https://github.com/YOUR_USERNAME/mio-plugin-sdk.git`
3. Install dependencies: `dart pub get`
4. Create a branch: `git checkout -b feature/my-feature`

## Development

### Prerequisites

- Dart SDK 3.10.8 or later
- Git

### Running Tests

```bash
dart test
```

### Running the Analyzer

```bash
dart analyze --fatal-infos
```

### Validating Examples

```bash
dart run bin/mio_test.dart --validate examples/dart/plugin.json
dart run bin/mio_test.dart --validate-skill examples/skills/web-research/skill.json
dart run bin/mio_test.dart --validate-agent examples/agents/research-assistant/agent.json
```

## Submitting Changes

1. Ensure all tests pass: `dart test`
2. Ensure no analyzer issues: `dart analyze --fatal-infos`
3. Commit with a clear message describing the change
4. Push to your fork
5. Open a pull request against `main`

### Commit Message Format

```
type: short description

Longer description if needed.
```

Types: `feat`, `fix`, `docs`, `refactor`, `test`, `chore`

## What to Contribute

- Bug fixes
- New manifest fields (with spec updates)
- Improved validation rules
- Better error messages
- Documentation improvements
- Example plugins, skills, or templates

## Code Style

- Follow Dart style conventions (`dart format`)
- Add doc comments for public APIs
- Keep functions focused and small
- Write tests for new functionality

## Questions?

Open an issue or reach out at [aiagentworkbench.com/contact](https://aiagentworkbench.com/contact).
