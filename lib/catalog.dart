// Copyright (c) 2026 Octal Networks, Inc. All rights reserved.
// Author: Robert Saunders
// Version: 2.0.0

import 'dart:convert';
import 'dart:io';

import 'agent_template.dart';
import 'plugin_manifest.dart';
import 'skill_manifest.dart';

/// In-memory catalog of plugins, skills, and agent templates.
///
/// Loads manifests from a directory tree and provides lookup by ID.
/// Can generate catalog index JSON for the website and developer portal.
class Catalog {
  Catalog({
    Map<String, PluginManifest>? plugins,
    Map<String, SkillManifest>? skills,
    Map<String, AgentTemplateManifest>? templates,
  })  : _plugins = plugins ?? {},
        _skills = skills ?? {},
        _templates = templates ?? {};

  final Map<String, PluginManifest> _plugins;
  final Map<String, SkillManifest> _skills;
  final Map<String, AgentTemplateManifest> _templates;

  Map<String, PluginManifest> get plugins => Map.unmodifiable(_plugins);
  Map<String, SkillManifest> get skills => Map.unmodifiable(_skills);
  Map<String, AgentTemplateManifest> get templates =>
      Map.unmodifiable(_templates);

  PluginManifest? getPlugin(String id) => _plugins[id];
  SkillManifest? getSkill(String id) => _skills[id];
  AgentTemplateManifest? getTemplate(String id) => _templates[id];

  void addPlugin(PluginManifest manifest) => _plugins[manifest.id] = manifest;
  void addSkill(SkillManifest manifest) => _skills[manifest.id] = manifest;
  void addTemplate(AgentTemplateManifest manifest) =>
      _templates[manifest.id] = manifest;

  /// Load all manifests from a base directory.
  ///
  /// Expected structure:
  /// ```
  /// baseDir/
  ///   plugins/
  ///     brave-search/plugin.json
  ///     web-fetch/plugin.json
  ///   skills/
  ///     web-research/skill.json
  ///   templates/
  ///     research-assistant/agent.json
  /// ```
  static Future<Catalog> loadFromDirectory(String basePath) async {
    final catalog = Catalog();
    final baseDir = Directory(basePath);
    if (!await baseDir.exists()) return catalog;

    await catalog._loadPlugins(Directory('$basePath/plugins'));
    await catalog._loadSkills(Directory('$basePath/skills'));
    await catalog._loadTemplates(Directory('$basePath/templates'));

    return catalog;
  }

  Future<void> _loadPlugins(Directory dir) async {
    if (!await dir.exists()) return;
    await for (final entity in dir.list()) {
      if (entity is Directory) {
        final manifestFile = File('${entity.path}/plugin.json');
        if (await manifestFile.exists()) {
          try {
            final manifest = await PluginManifest.loadFromFile(
                manifestFile.path);
            _plugins[manifest.id] = manifest;
          } catch (_) {
            // Skip malformed manifests
          }
        }
      }
    }
  }

  Future<void> _loadSkills(Directory dir) async {
    if (!await dir.exists()) return;
    await for (final entity in dir.list()) {
      if (entity is Directory) {
        final manifestFile = File('${entity.path}/skill.json');
        if (await manifestFile.exists()) {
          try {
            final manifest = await SkillManifest.loadFromFile(
                manifestFile.path);
            _skills[manifest.id] = manifest;
          } catch (_) {
            // Skip malformed manifests
          }
        }
      }
    }
  }

  Future<void> _loadTemplates(Directory dir) async {
    if (!await dir.exists()) return;
    await for (final entity in dir.list()) {
      if (entity is Directory) {
        final manifestFile = File('${entity.path}/agent.json');
        if (await manifestFile.exists()) {
          try {
            final manifest = await AgentTemplateManifest.loadFromFile(
                manifestFile.path);
            _templates[manifest.id] = manifest;
          } catch (_) {
            // Skip malformed manifests
          }
        }
      }
    }
  }

  /// Generate catalog index JSON for the developer portal.
  Map<String, dynamic> toIndexJson() => {
        'generated': DateTime.now().toUtc().toIso8601String(),
        'plugins': _plugins.values.map((p) => {
              'id': p.id,
              'name': p.name,
              'version': p.version,
              'vendor': p.vendor,
              'kind': p.kind,
              'description': p.description,
              'platforms': p.effectivePlatforms,
              'runtime_type': p.runtime.type,
            }).toList(),
        'skills': _skills.values.map((s) => {
              'id': s.id,
              'name': s.name,
              'version': s.version,
              'vendor': s.vendor,
              'description': s.description,
              'category': s.category,
              'tags': s.tags,
              'platforms': s.effectivePlatforms,
              'required_plugins': s.plugins.required,
            }).toList(),
        'templates': _templates.values.map((t) => {
              'id': t.id,
              'name': t.name,
              'version': t.version,
              'vendor': t.vendor,
              'description': t.description,
              'category': t.category,
              'tags': t.tags,
              'platforms': t.effectivePlatforms,
              'required_skills': t.skills.required,
            }).toList(),
      };

  /// Write the catalog index to a JSON file.
  Future<void> writeIndexJson(String path) async {
    final file = File(path);
    final encoder = const JsonEncoder.withIndent('  ');
    await file.writeAsString(encoder.convert(toIndexJson()));
  }
}
