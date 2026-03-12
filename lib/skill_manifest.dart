// Copyright (c) 2026 Octal Networks, Inc. All rights reserved.
// Author: Robert Saunders
// Version: 2.0.0

import 'dart:convert';
import 'dart:io';

/// Plugin dependency declaration for a skill.
class SkillPlugins {
  const SkillPlugins({
    this.required = const [],
    this.suggested = const [],
  });

  final List<String> required;
  final List<String> suggested;

  factory SkillPlugins.fromJson(Map<String, dynamic> json) {
    return SkillPlugins(
      required: _parseStringList(json['required']),
      suggested: _parseStringList(json['suggested']),
    );
  }

  Map<String, dynamic> toJson() => {
        'required': required,
        if (suggested.isNotEmpty) 'suggested': suggested,
      };

  static List<String> _parseStringList(dynamic raw) {
    if (raw is List) return raw.map((e) => e.toString()).toList();
    return const [];
  }
}

/// Compatibility flags for cross-ecosystem interop.
class SkillCompatibility {
  const SkillCompatibility({
    this.agentSkills = false,
    this.openClaw = false,
    this.mioVersion = '',
  });

  final bool agentSkills;
  final bool openClaw;
  final String mioVersion;

  factory SkillCompatibility.fromJson(Map<String, dynamic> json) {
    return SkillCompatibility(
      agentSkills: json['agentskills'] as bool? ?? false,
      openClaw: json['openclaw'] as bool? ?? false,
      mioVersion: json['mio'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        if (agentSkills) 'agentskills': true,
        if (openClaw) 'openclaw': true,
        if (mioVersion.isNotEmpty) 'mio': mioVersion,
      };
}

/// A skill manifest loaded from skill.json.
///
/// A skill packages one or more MIO plugins into a reusable capability
/// with agent instructions (SKILL.md) and metadata for catalog display.
class SkillManifest {
  const SkillManifest({
    required this.id,
    required this.name,
    this.version = '1.0.0',
    this.vendor = '',
    this.description = '',
    this.platforms = const [],
    this.category = '',
    this.tags = const [],
    required this.plugins,
    this.skillMd = 'SKILL.md',
    this.compatibility = const SkillCompatibility(),
    this.icon = '',
    this.homepage = '',
    this.license = '',
  });

  final String id;
  final String name;
  final String version;
  final String vendor;
  final String description;
  final List<String> platforms;
  final String category;
  final List<String> tags;
  final SkillPlugins plugins;
  final String skillMd;
  final SkillCompatibility compatibility;
  final String icon;
  final String homepage;
  final String license;

  /// Resolved platform list. If not specified, returns ['all'] (must be
  /// narrowed by the dependency resolver using actual plugin platforms).
  List<String> get effectivePlatforms =>
      platforms.isNotEmpty ? platforms : const ['all'];

  factory SkillManifest.fromJson(Map<String, dynamic> json) {
    return SkillManifest(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      version: json['version'] as String? ?? '1.0.0',
      vendor: json['vendor'] as String? ?? '',
      description: json['description'] as String? ?? '',
      platforms: _parseStringList(json['platforms']),
      category: json['category'] as String? ?? '',
      tags: _parseStringList(json['tags']),
      plugins: SkillPlugins.fromJson(
          (json['plugins'] as Map<String, dynamic>?) ?? const {}),
      skillMd: json['skill_md'] as String? ?? 'SKILL.md',
      compatibility: SkillCompatibility.fromJson(
          (json['compatibility'] as Map<String, dynamic>?) ?? const {}),
      icon: json['icon'] as String? ?? '',
      homepage: json['homepage'] as String? ?? '',
      license: json['license'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'version': version,
        if (vendor.isNotEmpty) 'vendor': vendor,
        if (description.isNotEmpty) 'description': description,
        if (platforms.isNotEmpty) 'platforms': platforms,
        if (category.isNotEmpty) 'category': category,
        if (tags.isNotEmpty) 'tags': tags,
        'plugins': plugins.toJson(),
        'skill_md': skillMd,
        if (compatibility.toJson().isNotEmpty)
          'compatibility': compatibility.toJson(),
        if (icon.isNotEmpty) 'icon': icon,
        if (homepage.isNotEmpty) 'homepage': homepage,
        if (license.isNotEmpty) 'license': license,
      };

  static List<String> _parseStringList(dynamic raw) {
    if (raw is List) return raw.map((e) => e.toString()).toList();
    return const [];
  }

  /// Load from a skill.json file.
  static Future<SkillManifest> loadFromFile(String path) async {
    final file = File(path);
    final content = await file.readAsString();
    final json = jsonDecode(content) as Map<String, dynamic>;
    return SkillManifest.fromJson(json);
  }

  /// Validate the manifest structure. Returns a list of issues.
  List<String> validate() {
    final issues = <String>[];
    if (id.isEmpty) issues.add('Skill "id" is empty');
    if (name.isEmpty) issues.add('Skill "name" is empty');
    if (!RegExp(r'^[a-z0-9][a-z0-9\-]*$').hasMatch(id)) {
      issues.add('Skill "id" should be kebab-case (got "$id")');
    }
    if (plugins.required.isEmpty) {
      issues.add('Skill must declare at least one required plugin');
    }
    final validCategories = {
      '', 'research', 'communication', 'development', 'productivity',
      'data', 'security', 'media', 'custom',
    };
    if (!validCategories.contains(category)) {
      issues.add('Unknown category "$category"');
    }
    return issues;
  }
}
