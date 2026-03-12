// Copyright (c) 2026 Octal Networks, Inc. All rights reserved.
// Author: Robert Saunders
// Version: 2.0.0

import 'dart:convert';
import 'dart:io';

/// Skill dependency declaration for an agent template.
class TemplateSkills {
  const TemplateSkills({
    this.required = const [],
    this.suggested = const [],
  });

  final List<String> required;
  final List<String> suggested;

  factory TemplateSkills.fromJson(Map<String, dynamic> json) {
    return TemplateSkills(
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

/// Personality configuration for an agent template.
class TemplatePersonality {
  const TemplatePersonality({
    this.soulMd = 'SOUL.md',
    this.bootMd = '',
    this.style = '',
    this.tone = '',
  });

  final String soulMd;
  final String bootMd;
  final String style;
  final String tone;

  factory TemplatePersonality.fromJson(Map<String, dynamic> json) {
    return TemplatePersonality(
      soulMd: json['soul_md'] as String? ?? 'SOUL.md',
      bootMd: json['boot_md'] as String? ?? '',
      style: json['style'] as String? ?? '',
      tone: json['tone'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'soul_md': soulMd,
        if (bootMd.isNotEmpty) 'boot_md': bootMd,
        if (style.isNotEmpty) 'style': style,
        if (tone.isNotEmpty) 'tone': tone,
      };
}

/// Default model/inference settings for an agent template.
class TemplateDefaults {
  const TemplateDefaults({
    this.model = 'auto',
    this.temperature,
    this.maxTokens,
  });

  final String model;
  final double? temperature;
  final int? maxTokens;

  factory TemplateDefaults.fromJson(Map<String, dynamic> json) {
    return TemplateDefaults(
      model: json['model'] as String? ?? 'auto',
      temperature: (json['temperature'] as num?)?.toDouble(),
      maxTokens: json['max_tokens'] as int?,
    );
  }

  Map<String, dynamic> toJson() => {
        'model': model,
        if (temperature != null) 'temperature': temperature,
        if (maxTokens != null) 'max_tokens': maxTokens,
      };
}

/// An agent template manifest loaded from agent.json.
///
/// Templates compose skills into complete agent personas with personality,
/// default settings, and metadata for gallery display.
class AgentTemplateManifest {
  const AgentTemplateManifest({
    required this.id,
    required this.name,
    this.version = '1.0.0',
    this.vendor = '',
    this.description = '',
    this.platforms = const [],
    this.category = '',
    this.tags = const [],
    required this.skills,
    this.personality = const TemplatePersonality(),
    this.defaults = const TemplateDefaults(),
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
  final TemplateSkills skills;
  final TemplatePersonality personality;
  final TemplateDefaults defaults;
  final String icon;
  final String homepage;
  final String license;

  /// Resolved platform list. If not specified, returns ['all'] (must be
  /// narrowed by the dependency resolver using actual skill platforms).
  List<String> get effectivePlatforms =>
      platforms.isNotEmpty ? platforms : const ['all'];

  factory AgentTemplateManifest.fromJson(Map<String, dynamic> json) {
    return AgentTemplateManifest(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      version: json['version'] as String? ?? '1.0.0',
      vendor: json['vendor'] as String? ?? '',
      description: json['description'] as String? ?? '',
      platforms: _parseStringList(json['platforms']),
      category: json['category'] as String? ?? '',
      tags: _parseStringList(json['tags']),
      skills: TemplateSkills.fromJson(
          (json['skills'] as Map<String, dynamic>?) ?? const {}),
      personality: TemplatePersonality.fromJson(
          (json['personality'] as Map<String, dynamic>?) ?? const {}),
      defaults: TemplateDefaults.fromJson(
          (json['defaults'] as Map<String, dynamic>?) ?? const {}),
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
        'skills': skills.toJson(),
        'personality': personality.toJson(),
        if (defaults.toJson().length > 1) 'defaults': defaults.toJson(),
        if (icon.isNotEmpty) 'icon': icon,
        if (homepage.isNotEmpty) 'homepage': homepage,
        if (license.isNotEmpty) 'license': license,
      };

  static List<String> _parseStringList(dynamic raw) {
    if (raw is List) return raw.map((e) => e.toString()).toList();
    return const [];
  }

  /// Load from an agent.json file.
  static Future<AgentTemplateManifest> loadFromFile(String path) async {
    final file = File(path);
    final content = await file.readAsString();
    final json = jsonDecode(content) as Map<String, dynamic>;
    return AgentTemplateManifest.fromJson(json);
  }

  /// Validate the manifest structure. Returns a list of issues.
  List<String> validate() {
    final issues = <String>[];
    if (id.isEmpty) issues.add('Template "id" is empty');
    if (name.isEmpty) issues.add('Template "name" is empty');
    if (!RegExp(r'^[a-z0-9][a-z0-9\-]*$').hasMatch(id)) {
      issues.add('Template "id" should be kebab-case (got "$id")');
    }
    if (skills.required.isEmpty) {
      issues.add('Template must declare at least one required skill');
    }
    return issues;
  }
}
