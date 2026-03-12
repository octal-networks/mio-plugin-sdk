// Copyright (c) 2026 Octal Networks, Inc. All rights reserved.
// Author: Robert Saunders
// Version: 2.0.0

/// MIO Plugin SDK — build plugins, skills, and agent templates for the
/// MIO Orchestrator.
///
/// This package provides the core interfaces, AVP dictionary system,
/// skill/template manifest schemas, platform compatibility utilities,
/// dependency resolution, and a test harness.
///
/// For script-based plugins (Python, Node.js, Bash), see the JSON-RPC
/// protocol documentation in docs/SCRIPT_PROTOCOL.md.
library mio_plugin_sdk;

export 'agent_template.dart';
export 'catalog.dart';
export 'dependency_resolver.dart';
export 'mio_plugin.dart';
export 'platform_compat.dart';
export 'plugin_manifest.dart';
export 'skill_manifest.dart';
export 'testing/testing.dart';
