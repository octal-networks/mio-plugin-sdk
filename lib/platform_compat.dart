// Copyright (c) 2026 Octal Networks, Inc. All rights reserved.
// Author: Robert Saunders
// Version: 2.0.0

/// Platform compatibility utilities for the MIO ecosystem.
///
/// Plugins, skills, and agent templates declare which platforms they support.
/// This module resolves platform groups and computes compatibility across
/// the dependency chain.

/// Platform group expansions.
const platformGroups = <String, List<String>>{
  'all': ['linux', 'macos', 'windows', 'ios', 'android'],
  'desktop': ['linux', 'macos', 'windows'],
  'mobile': ['ios', 'android'],
};

/// All recognized individual platform identifiers.
const allPlatformIds = {'linux', 'macos', 'windows', 'ios', 'android'};

/// Expand a list of platform strings (which may contain groups like 'all',
/// 'desktop', 'mobile') into a set of individual platform identifiers.
Set<String> expandPlatforms(List<String> platforms) {
  if (platforms.isEmpty) return allPlatformIds;
  final result = <String>{};
  for (final p in platforms) {
    final group = platformGroups[p];
    if (group != null) {
      result.addAll(group);
    } else if (allPlatformIds.contains(p)) {
      result.add(p);
    }
  }
  return result.isEmpty ? allPlatformIds : result;
}

/// Compute the intersection of multiple platform sets.
/// Used to determine skill/template compatibility from their dependencies.
Set<String> intersectPlatforms(List<List<String>> platformLists) {
  if (platformLists.isEmpty) return allPlatformIds;
  var result = expandPlatforms(platformLists.first);
  for (var i = 1; i < platformLists.length; i++) {
    result = result.intersection(expandPlatforms(platformLists[i]));
  }
  return result;
}

/// Collapse a set of individual platforms back to the most compact
/// representation using groups where possible.
List<String> collapsePlatforms(Set<String> platforms) {
  if (platforms.containsAll(allPlatformIds)) return const ['all'];
  final result = <String>[];
  final remaining = Set<String>.of(platforms);

  if (remaining.containsAll(platformGroups['desktop']!)) {
    result.add('desktop');
    remaining.removeAll(platformGroups['desktop']!);
  }
  if (remaining.containsAll(platformGroups['mobile']!)) {
    result.add('mobile');
    remaining.removeAll(platformGroups['mobile']!);
  }
  result.addAll(remaining);
  return result;
}

/// Check whether a set of platforms supports a specific target platform.
bool supportsPlatform(List<String> platforms, String target) {
  return expandPlatforms(platforms).contains(target);
}

/// Infer platforms from a plugin runtime type.
List<String> inferPlatformsFromRuntime(String runtimeType) {
  if (runtimeType == 'dart' || runtimeType == 'http') {
    return const ['all'];
  }
  if (runtimeType.startsWith('script:')) {
    return const ['desktop'];
  }
  return const ['all'];
}
