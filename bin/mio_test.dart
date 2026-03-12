// Copyright (c) 2026 Octal Networks, Inc. All rights reserved.
// Author: Robert Saunders
// Version: 2.0.0

import 'dart:convert';
import 'dart:io';

import 'package:mio_plugin_sdk/mio_plugin_sdk.dart';

const _version = '2.0.0';

void main(List<String> args) async {
  if (args.isEmpty || args.contains('--help') || args.contains('-h')) {
    _printUsage();
    exit(0);
  }

  if (args.contains('--version')) {
    print('mio_test v$_version');
    exit(0);
  }

  // Skill validation mode
  if (args.contains('--validate-skill')) {
    _validateSkill(args);
    return;
  }

  // Agent template validation mode
  if (args.contains('--validate-agent')) {
    _validateAgent(args);
    return;
  }

  // Parse arguments
  String? pluginDir;
  var mode = TestMode.mock;
  var verbose = false;
  var jsonOutput = false;
  var validateOnly = false;
  final configEntries = <String, String>{};

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    switch (arg) {
      case '--live':
        mode = TestMode.live;
        break;
      case '--mock':
        mode = TestMode.mock;
        break;
      case '--verbose':
      case '-v':
        verbose = true;
        break;
      case '--json':
        jsonOutput = true;
        break;
      case '--validate-only':
        validateOnly = true;
        break;
      case '--config':
      case '-c':
        if (i + 1 < args.length) {
          i++;
          final pair = args[i];
          final eq = pair.indexOf('=');
          if (eq > 0) {
            configEntries[pair.substring(0, eq)] = pair.substring(eq + 1);
          } else {
            stderr.writeln('Invalid config format: $pair (expected key=value)');
            exit(1);
          }
        }
        break;
      case '--config-file':
        if (i + 1 < args.length) {
          i++;
          final file = File(args[i]);
          if (!file.existsSync()) {
            stderr.writeln('Config file not found: ${args[i]}');
            exit(1);
          }
          final json =
              jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
          json.forEach((k, v) => configEntries[k] = v.toString());
        }
        break;
      default:
        if (!arg.startsWith('-')) {
          pluginDir = arg;
        } else {
          stderr.writeln('Unknown option: $arg');
          _printUsage();
          exit(1);
        }
    }
  }

  if (pluginDir == null) {
    stderr.writeln('Error: No plugin directory specified.');
    _printUsage();
    exit(1);
  }

  final manifestPath = '$pluginDir/plugin.json';
  if (!File(manifestPath).existsSync()) {
    stderr.writeln('Error: No plugin.json found in $pluginDir');
    exit(1);
  }

  if (!jsonOutput) {
    print('MIO Plugin Test Harness v$_version');
    print('Mode: ${mode.name}');
    if (mode == TestMode.live) {
      print('WARNING: Live mode makes real HTTP calls to external services.');
      print('');
    }
  }

  final harness = PluginTestHarness.fromManifest(
    manifestPath,
    mode: mode,
    config: configEntries,
    verbose: verbose,
  );

  if (validateOnly) {
    final issues = harness.validateManifest();
    if (jsonOutput) {
      print(jsonEncode({'valid': issues.isEmpty, 'issues': issues}));
    } else {
      if (issues.isEmpty) {
        print('Manifest is valid.');
      } else {
        print('Manifest validation found ${issues.length} issue(s):');
        for (final issue in issues) {
          print('  - $issue');
        }
      }
    }
    exit(issues.isEmpty ? 0 : 1);
  }

  final report = await harness.runAll();

  if (jsonOutput) {
    print(jsonEncode(report.toJson()));
  } else {
    print(report);
  }

  exit(report.allPassed ? 0 : 1);
}

void _validateSkill(List<String> args) {
  final jsonOutput = args.contains('--json');
  final dir = args.where((a) => !a.startsWith('-')).firstOrNull;
  if (dir == null) {
    stderr.writeln('Error: No skill directory specified.');
    exit(1);
  }

  final manifestPath = '$dir/skill.json';
  if (!File(manifestPath).existsSync()) {
    stderr.writeln('Error: No skill.json found in $dir');
    exit(1);
  }

  final content = File(manifestPath).readAsStringSync();
  final json = jsonDecode(content) as Map<String, dynamic>;
  final manifest = SkillManifest.fromJson(json);
  final issues = manifest.validate();

  if (jsonOutput) {
    print(jsonEncode({'valid': issues.isEmpty, 'issues': issues}));
  } else {
    print('MIO Skill Validator v$_version');
    print('Skill: ${manifest.id} (${manifest.name})');
    if (issues.isEmpty) {
      print('Manifest is valid.');
    } else {
      print('Found ${issues.length} issue(s):');
      for (final issue in issues) {
        print('  - $issue');
      }
    }
  }
  exit(issues.isEmpty ? 0 : 1);
}

void _validateAgent(List<String> args) {
  final jsonOutput = args.contains('--json');
  final dir = args.where((a) => !a.startsWith('-')).firstOrNull;
  if (dir == null) {
    stderr.writeln('Error: No agent template directory specified.');
    exit(1);
  }

  final manifestPath = '$dir/agent.json';
  if (!File(manifestPath).existsSync()) {
    stderr.writeln('Error: No agent.json found in $dir');
    exit(1);
  }

  final content = File(manifestPath).readAsStringSync();
  final json = jsonDecode(content) as Map<String, dynamic>;
  final manifest = AgentTemplateManifest.fromJson(json);
  final issues = manifest.validate();

  if (jsonOutput) {
    print(jsonEncode({'valid': issues.isEmpty, 'issues': issues}));
  } else {
    print('MIO Agent Template Validator v$_version');
    print('Template: ${manifest.id} (${manifest.name})');
    if (issues.isEmpty) {
      print('Manifest is valid.');
    } else {
      print('Found ${issues.length} issue(s):');
      for (final issue in issues) {
        print('  - $issue');
      }
    }
  }
  exit(issues.isEmpty ? 0 : 1);
}

void _printUsage() {
  print('''
MIO Plugin Test Harness v$_version

Usage:
  dart run mio_plugin_sdk:mio_test [options] <plugin-dir>
  dart run mio_plugin_sdk:mio_test --validate-skill <skill-dir>
  dart run mio_plugin_sdk:mio_test --validate-agent <template-dir>

Arguments:
  <dir>                 Path to the plugin/skill/template directory

Options:
  --mock                Run in mock mode (default) — no real HTTP calls
  --live                Run in live mode — makes real HTTP calls to services
  --validate-only       Only validate the plugin manifest, don't execute
  --validate-skill      Validate a skill.json manifest
  --validate-agent      Validate an agent.json template manifest
  -c, --config key=val  Provide a config value (repeat for multiple)
  --config-file <path>  Load config from a JSON file
  -v, --verbose         Show detailed debug output
  --json                Output results as JSON
  -h, --help            Show this help
  --version             Show version

Examples:
  # Validate plugin manifest
  dart run mio_plugin_sdk:mio_test --validate-only examples/python

  # Validate skill manifest
  dart run mio_plugin_sdk:mio_test --validate-skill examples/skills/web-research

  # Validate agent template manifest
  dart run mio_plugin_sdk:mio_test --validate-agent examples/agents/research-assistant

  # Run plugin tests in mock mode
  dart run mio_plugin_sdk:mio_test examples/python

  # Run plugin tests in live mode with API key
  dart run mio_plugin_sdk:mio_test --live -c api_key=sk-xxx examples/python
''');
}
