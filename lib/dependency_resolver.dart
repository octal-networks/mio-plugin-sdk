// Copyright (c) 2026 Octal Networks, Inc. All rights reserved.
// Author: Robert Saunders
// Version: 2.0.0

import 'agent_template.dart';
import 'platform_compat.dart';
import 'plugin_manifest.dart';
import 'skill_manifest.dart';

/// Result of resolving an agent template's full dependency tree.
class ResolvedAgent {
  const ResolvedAgent({
    required this.templateId,
    required this.requiredPlugins,
    this.suggestedPlugins = const {},
    this.unconfiguredPlugins = const [],
    this.missingSkills = const [],
    this.missingPlugins = const [],
    this.platformIssues = const [],
    this.resolvedPlatforms = const [],
  });

  final String templateId;
  final Set<String> requiredPlugins;
  final Set<String> suggestedPlugins;
  final List<String> unconfiguredPlugins;
  final List<String> missingSkills;
  final List<String> missingPlugins;
  final List<String> platformIssues;
  final List<String> resolvedPlatforms;

  bool get hasErrors =>
      missingSkills.isNotEmpty ||
      missingPlugins.isNotEmpty ||
      platformIssues.isNotEmpty;

  bool get isFullyConfigured => unconfiguredPlugins.isEmpty;

  Map<String, dynamic> toJson() => {
        'template_id': templateId,
        'required_plugins': requiredPlugins.toList(),
        'suggested_plugins': suggestedPlugins.toList(),
        'unconfigured_plugins': unconfiguredPlugins,
        'missing_skills': missingSkills,
        'missing_plugins': missingPlugins,
        'platform_issues': platformIssues,
        'resolved_platforms': resolvedPlatforms,
        'has_errors': hasErrors,
        'is_fully_configured': isFullyConfigured,
      };
}

/// Result of resolving a skill's plugin dependencies.
class ResolvedSkill {
  const ResolvedSkill({
    required this.skillId,
    required this.requiredPlugins,
    this.suggestedPlugins = const {},
    this.missingPlugins = const [],
    this.resolvedPlatforms = const [],
  });

  final String skillId;
  final Set<String> requiredPlugins;
  final Set<String> suggestedPlugins;
  final List<String> missingPlugins;
  final List<String> resolvedPlatforms;

  Map<String, dynamic> toJson() => {
        'skill_id': skillId,
        'required_plugins': requiredPlugins.toList(),
        'suggested_plugins': suggestedPlugins.toList(),
        'missing_plugins': missingPlugins,
        'resolved_platforms': resolvedPlatforms,
      };
}

/// Resolves dependency trees for skills and agent templates.
///
/// Given lookup functions for plugins and skills, computes the full set of
/// required plugins, platform compatibility, and missing dependencies.
class DependencyResolver {
  DependencyResolver({
    required this.getPlugin,
    required this.getSkill,
    this.isPluginConfigured,
  });

  /// Lookup a plugin manifest by ID. Returns null if not found.
  final PluginManifest? Function(String id) getPlugin;

  /// Lookup a skill manifest by ID. Returns null if not found.
  final SkillManifest? Function(String id) getSkill;

  /// Check whether a plugin has been configured (API keys entered).
  /// If null, all plugins are assumed configured.
  final bool Function(String pluginId)? isPluginConfigured;

  /// Resolve a skill's plugin dependencies.
  ResolvedSkill resolveSkill(SkillManifest skill) {
    final required = <String>{};
    final suggested = <String>{};
    final missing = <String>[];
    final pluginPlatforms = <List<String>>[];

    for (final pluginId in skill.plugins.required) {
      required.add(pluginId);
      final plugin = getPlugin(pluginId);
      if (plugin == null) {
        missing.add(pluginId);
      } else {
        pluginPlatforms.add(plugin.effectivePlatforms);
      }
    }

    for (final pluginId in skill.plugins.suggested) {
      if (!required.contains(pluginId)) {
        suggested.add(pluginId);
      }
    }

    final platforms = pluginPlatforms.isEmpty
        ? expandPlatforms(skill.effectivePlatforms)
        : intersectPlatforms(pluginPlatforms);

    return ResolvedSkill(
      skillId: skill.id,
      requiredPlugins: required,
      suggestedPlugins: suggested,
      missingPlugins: missing,
      resolvedPlatforms: collapsePlatforms(platforms),
    );
  }

  /// Resolve an agent template's full dependency tree.
  ResolvedAgent resolveTemplate(AgentTemplateManifest template) {
    final requiredPlugins = <String>{};
    final suggestedPlugins = <String>{};
    final missingSkills = <String>[];
    final missingPlugins = <String>{};
    final platformIssues = <String>[];
    final skillPlatforms = <List<String>>[];

    for (final skillId in template.skills.required) {
      final skill = getSkill(skillId);
      if (skill == null) {
        missingSkills.add(skillId);
        continue;
      }

      final resolved = resolveSkill(skill);
      requiredPlugins.addAll(resolved.requiredPlugins);
      missingPlugins.addAll(resolved.missingPlugins);
      skillPlatforms.add(resolved.resolvedPlatforms);
    }

    for (final skillId in template.skills.suggested) {
      final skill = getSkill(skillId);
      if (skill != null) {
        final resolved = resolveSkill(skill);
        for (final p in resolved.requiredPlugins) {
          if (!requiredPlugins.contains(p)) suggestedPlugins.add(p);
        }
      }
    }

    // Remove required from suggested
    suggestedPlugins.removeAll(requiredPlugins);

    // Compute unconfigured plugins
    final unconfigured = <String>[];
    if (isPluginConfigured != null) {
      for (final pluginId in requiredPlugins) {
        if (!missingPlugins.contains(pluginId) &&
            !isPluginConfigured!(pluginId)) {
          unconfigured.add(pluginId);
        }
      }
    }

    // Compute platform compatibility
    final platforms = skillPlatforms.isEmpty
        ? expandPlatforms(template.effectivePlatforms)
        : intersectPlatforms(skillPlatforms);

    return ResolvedAgent(
      templateId: template.id,
      requiredPlugins: requiredPlugins,
      suggestedPlugins: suggestedPlugins,
      unconfiguredPlugins: unconfigured,
      missingSkills: missingSkills,
      missingPlugins: missingPlugins.toList(),
      platformIssues: platformIssues,
      resolvedPlatforms: collapsePlatforms(platforms),
    );
  }
}
