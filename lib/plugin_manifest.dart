// Copyright (c) 2026 Octal Networks, Inc. All rights reserved.
// Author: Robert Saunders
// Version: 1.0.0

import 'dart:convert';
import 'dart:io';

// ---------------------------------------------------------------------------
// AVP Attribute Types — the type system for dictionary entries
// ---------------------------------------------------------------------------

enum AvpType {
  string,
  integer,
  boolean,
  url,
  json,
  secret,
  enum_;

  static AvpType fromString(String s) {
    switch (s.toLowerCase()) {
      case 'string':
        return AvpType.string;
      case 'integer':
      case 'int':
        return AvpType.integer;
      case 'boolean':
      case 'bool':
        return AvpType.boolean;
      case 'url':
        return AvpType.url;
      case 'json':
      case 'object':
        return AvpType.json;
      case 'secret':
      case 'password':
        return AvpType.secret;
      case 'enum':
        return AvpType.enum_;
      default:
        return AvpType.string;
    }
  }

  String toJsonString() {
    if (this == AvpType.enum_) return 'enum';
    return name;
  }
}

// ---------------------------------------------------------------------------
// AVP Attribute — a single typed attribute-value pair definition
// ---------------------------------------------------------------------------

class AvpAttribute {
  const AvpAttribute({
    required this.name,
    required this.type,
    this.required = false,
    this.label = '',
    this.hint = '',
    this.description = '',
    this.defaultValue,
    this.enumValues,
    this.securityCategory = 'config',
    this.injectAs,
  });

  final String name;
  final AvpType type;
  final bool required;
  final String label;
  final String hint;
  final String description;
  final dynamic defaultValue;

  /// For enum type: allowed values.
  final List<String>? enumValues;

  /// 'config' (non-security) or 'capability' (deny-by-default).
  final String securityCategory;

  /// For secret types in proxy_request: the HTTP header name to inject into.
  final String? injectAs;

  factory AvpAttribute.fromJson(Map<String, dynamic> json) {
    return AvpAttribute(
      name: json['name'] as String? ?? '',
      type: AvpType.fromString(json['type'] as String? ?? 'string'),
      required: json['required'] as bool? ?? false,
      label: json['label'] as String? ?? '',
      hint: json['hint'] as String? ?? '',
      description: json['description'] as String? ?? '',
      defaultValue: json['default'],
      enumValues: (json['enum_values'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList(),
      securityCategory: json['security_category'] as String? ?? 'config',
      injectAs: json['inject_as'] as String?,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name,
        'type': type.toJsonString(),
        'required': required,
        if (label.isNotEmpty) 'label': label,
        if (hint.isNotEmpty) 'hint': hint,
        if (description.isNotEmpty) 'description': description,
        if (defaultValue != null) 'default': defaultValue,
        if (enumValues != null) 'enum_values': enumValues,
        if (securityCategory != 'config')
          'security_category': securityCategory,
        if (injectAs != null) 'inject_as': injectAs,
      };
}

// ---------------------------------------------------------------------------
// AVP Dictionary — the full set of config/input/output attributes
// ---------------------------------------------------------------------------

class AvpDictionary {
  const AvpDictionary({
    this.config = const [],
    this.input = const [],
    this.output = const [],
  });

  final List<AvpAttribute> config;
  final List<AvpAttribute> input;
  final List<AvpAttribute> output;

  factory AvpDictionary.fromJson(Map<String, dynamic> json) {
    return AvpDictionary(
      config: _parseAttrs(json['config']),
      input: _parseAttrs(json['input']),
      output: _parseAttrs(json['output']),
    );
  }

  static List<AvpAttribute> _parseAttrs(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(AvpAttribute.fromJson)
        .toList();
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'config': config.map((a) => a.toJson()).toList(),
        'input': input.map((a) => a.toJson()).toList(),
        'output': output.map((a) => a.toJson()).toList(),
      };

  /// Validate input AVPs against the dictionary. Returns a list of errors.
  List<String> validateInput(Map<String, dynamic> params) {
    final errors = <String>[];
    for (final attr in input) {
      if (attr.required && !params.containsKey(attr.name)) {
        errors.add('Missing required input: "${attr.name}"');
      }
      if (params.containsKey(attr.name) && attr.type == AvpType.enum_) {
        final val = params[attr.name]?.toString() ?? '';
        if (attr.enumValues != null && !attr.enumValues!.contains(val)) {
          errors.add(
              '"${attr.name}" must be one of ${attr.enumValues}, got "$val"');
        }
      }
    }
    return errors;
  }

  /// Apply defaults from the dictionary to input params.
  Map<String, dynamic> applyDefaults(Map<String, dynamic> params) {
    final result = Map<String, dynamic>.of(params);
    for (final attr in input) {
      if (!result.containsKey(attr.name) && attr.defaultValue != null) {
        result[attr.name] = attr.defaultValue;
      }
    }
    return result;
  }

  /// Validate config AVPs against the dictionary. Returns a list of errors.
  List<String> validateConfig(Map<String, dynamic> params) {
    final errors = <String>[];
    for (final attr in config) {
      if (attr.required && !params.containsKey(attr.name)) {
        errors.add('Missing required config: "${attr.name}"');
      }
      if (params.containsKey(attr.name)) {
        final val = params[attr.name];
        if (attr.type == AvpType.enum_) {
          final s = val?.toString() ?? '';
          if (attr.enumValues != null && !attr.enumValues!.contains(s)) {
            errors.add(
                '"${attr.name}" must be one of ${attr.enumValues}, got "$s"');
          }
        }
        if (attr.type == AvpType.integer && val is! int) {
          if (val is String && int.tryParse(val) == null) {
            errors.add('"${attr.name}" must be an integer, got "$val"');
          }
        }
        if (attr.type == AvpType.boolean && val is! bool) {
          if (val is String && val != 'true' && val != 'false') {
            errors.add('"${attr.name}" must be a boolean, got "$val"');
          }
        }
      }
    }
    return errors;
  }

  /// Returns names of all secret config attributes.
  List<String> get secretConfigNames =>
      config.where((a) => a.type == AvpType.secret).map((a) => a.name).toList();
}

// ---------------------------------------------------------------------------
// Plugin Runtime — describes how the plugin is executed
// ---------------------------------------------------------------------------

class PluginRuntime {
  const PluginRuntime({
    required this.type,
    this.entry = '',
    this.command = '',
    this.healthEndpoint = '',
  });

  /// 'dart', 'script:python', 'script:node', 'script:bash', 'http'
  final String type;

  /// Entry point: binary path (dart), script path (script:*), or base URL (http).
  final String entry;

  /// Override command for script runtimes (e.g., 'python3', 'node').
  final String command;

  /// Health check endpoint for http runtime.
  final String healthEndpoint;

  bool get isDart => type == 'dart';
  bool get isScript => type.startsWith('script:');
  bool get isHttp => type == 'http';

  String get scriptInterpreter {
    if (!isScript) return '';
    final lang = type.split(':').last;
    switch (lang) {
      case 'python':
        return command.isNotEmpty ? command : 'python3';
      case 'node':
        return command.isNotEmpty ? command : 'node';
      case 'bash':
        return command.isNotEmpty ? command : 'bash';
      default:
        return command.isNotEmpty ? command : lang;
    }
  }

  factory PluginRuntime.fromJson(Map<String, dynamic> json) {
    return PluginRuntime(
      type: json['type'] as String? ?? 'dart',
      entry: json['entry'] as String? ?? '',
      command: json['command'] as String? ?? '',
      healthEndpoint: json['health_endpoint'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'type': type,
        if (entry.isNotEmpty) 'entry': entry,
        if (command.isNotEmpty) 'command': command,
        if (healthEndpoint.isNotEmpty) 'health_endpoint': healthEndpoint,
      };
}

// ---------------------------------------------------------------------------
// Plugin Test Spec — declares how to test the plugin
// ---------------------------------------------------------------------------

class PluginTestSpec {
  const PluginTestSpec({
    this.input = const <String, dynamic>{},
    this.expectOk = true,
  });

  final Map<String, dynamic> input;
  final bool expectOk;

  factory PluginTestSpec.fromJson(Map<String, dynamic> json) {
    return PluginTestSpec(
      input: (json['input'] as Map<String, dynamic>?) ?? const {},
      expectOk: (json['expect'] as Map<String, dynamic>?)?['ok'] as bool? ??
          true,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'input': input,
        'expect': {'ok': expectOk},
      };
}

// ---------------------------------------------------------------------------
// Plugin Manifest — the complete plugin.json representation
// ---------------------------------------------------------------------------

class PluginManifest {
  const PluginManifest({
    required this.id,
    required this.name,
    this.version = '1.0.0',
    this.vendor = '',
    this.kind = 'service',
    this.platforms = const [],
    required this.runtime,
    required this.dictionary,
    this.test,
    this.setupGuide = '',
    this.description = '',
    this.isBuiltIn = false,
  });

  final String id;
  final String name;
  final String version;
  final String vendor;

  /// 'service', 'channel', 'tool'
  final String kind;

  /// Platform compatibility: 'all', 'desktop', 'mobile', 'linux', 'macos',
  /// 'windows', 'ios', 'android'. Empty list means auto-infer from runtime.
  final List<String> platforms;

  final PluginRuntime runtime;
  final AvpDictionary dictionary;
  final PluginTestSpec? test;
  final String setupGuide;
  final String description;

  /// True for the 9 built-in planes compiled into the binary.
  final bool isBuiltIn;

  /// Resolved platform list — auto-infers from runtime if not specified.
  List<String> get effectivePlatforms {
    if (platforms.isNotEmpty) return platforms;
    if (runtime.isDart || runtime.isHttp) return const ['all'];
    if (runtime.isScript) return const ['desktop'];
    return const ['all'];
  }

  factory PluginManifest.fromJson(Map<String, dynamic> json,
      {bool isBuiltIn = false}) {
    return PluginManifest(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      version: json['version'] as String? ?? '1.0.0',
      vendor: json['vendor'] as String? ?? '',
      kind: json['kind'] as String? ?? 'service',
      platforms: _parsePlatforms(json['platforms']),
      runtime: PluginRuntime.fromJson(
          (json['runtime'] as Map<String, dynamic>?) ?? const {}),
      dictionary: AvpDictionary.fromJson(
          (json['dictionary'] as Map<String, dynamic>?) ?? const {}),
      test: json['test'] != null
          ? PluginTestSpec.fromJson(json['test'] as Map<String, dynamic>)
          : null,
      setupGuide: json['setup_guide'] as String? ?? '',
      description: json['description'] as String? ?? '',
      isBuiltIn: isBuiltIn,
    );
  }

  static List<String> _parsePlatforms(dynamic raw) {
    if (raw is List) return raw.map((e) => e.toString()).toList();
    return const [];
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'version': version,
        if (vendor.isNotEmpty) 'vendor': vendor,
        'kind': kind,
        if (platforms.isNotEmpty) 'platforms': platforms,
        'runtime': runtime.toJson(),
        'dictionary': dictionary.toJson(),
        if (test != null) 'test': test!.toJson(),
        if (setupGuide.isNotEmpty) 'setup_guide': setupGuide,
        if (description.isNotEmpty) 'description': description,
      };

  /// Load a manifest from a plugin.json file.
  static Future<PluginManifest> loadFromFile(String path) async {
    final file = File(path);
    final content = await file.readAsString();
    final json = jsonDecode(content) as Map<String, dynamic>;
    return PluginManifest.fromJson(json);
  }
}
