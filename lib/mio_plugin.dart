// Copyright (c) 2026 Octal Networks, Inc. All rights reserved.
// Author: Robert Saunders
// Version: 1.0.0

import 'dart:async';
import 'plugin_manifest.dart';

/// The return type from every plugin execution.
class PluginResult {
  const PluginResult({
    required this.ok,
    required this.data,
    this.error,
  });

  final bool ok;
  final Map<String, dynamic> data;
  final String? error;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'ok': ok,
        'data': data,
        if (error != null) 'error': error,
      };

  factory PluginResult.fromJson(Map<String, dynamic> json) {
    return PluginResult(
      ok: json['ok'] as bool? ?? false,
      data: (json['data'] as Map<String, dynamic>?) ?? const {},
      error: json['error'] as String?,
    );
  }

  factory PluginResult.failure(String message) =>
      PluginResult(ok: false, data: const {}, error: message);
}

/// The abstract interface every MIO plugin must implement.
///
/// Plugins define their capabilities through an [PluginManifest] that includes
/// an AVP (Attribute-Value Pair) dictionary describing config, input, and
/// output parameters.
abstract class MioPlugin {
  /// Unique plugin identifier matching plugin.json 'id'.
  String get id;

  /// Semver version string.
  String get version;

  /// The full manifest (dictionary, runtime config, test spec, etc.).
  PluginManifest get manifest;

  /// Execute the plugin with validated input AVPs and decrypted config.
  ///
  /// [input] contains input AVPs (already validated and defaults applied).
  /// [config] contains decrypted config AVPs from the encrypted key store.
  /// For script runtimes, secret config values are NOT in [config] — they are
  /// available only through the proxy_request mechanism.
  Future<PluginResult> execute({
    required Map<String, dynamic> input,
    required Map<String, String> config,
  });

  /// Test connectivity using the provided config.
  Future<PluginResult> testConnection({
    required Map<String, String> config,
  });
}
