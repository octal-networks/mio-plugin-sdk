// Copyright (c) 2026 Octal Networks, Inc. All rights reserved.
// Author: Robert Saunders
// Version: 1.0.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../mio_plugin.dart';
import '../plugin_manifest.dart';
import 'mock_proxy_handler.dart';
import 'script_test_runner.dart';
import 'test_report.dart';

/// Test mode: mock (canned responses) or live (real HTTP calls).
enum TestMode { mock, live }

/// Test harness for MIO plugins.
///
/// Supports both Dart plugins (via [MioPlugin] interface) and script plugins
/// (via subprocess JSON-RPC protocol). Provides manifest validation, AVP
/// validation, execution testing, and connectivity testing in both mock and
/// live modes.
///
/// ```dart
/// final harness = PluginTestHarness.forDartPlugin(MyPlugin());
/// final report = await harness.runAll();
/// print(report);
/// ```
class PluginTestHarness {
  PluginTestHarness._({
    required this.manifest,
    required this.mode,
    this.dartPlugin,
    this.pluginDir,
    this.config = const {},
    MockProxyHandler? proxyHandler,
    this.verbose = false,
  }) : proxyHandler = proxyHandler ?? MockProxyHandler();

  /// Create a harness for a Dart plugin instance.
  factory PluginTestHarness.forDartPlugin(
    MioPlugin plugin, {
    TestMode mode = TestMode.mock,
    Map<String, String> config = const {},
    MockProxyHandler? proxyHandler,
    bool verbose = false,
  }) {
    return PluginTestHarness._(
      manifest: plugin.manifest,
      mode: mode,
      dartPlugin: plugin,
      config: config,
      proxyHandler: proxyHandler,
      verbose: verbose,
    );
  }

  /// Create a harness for a script plugin from its directory.
  factory PluginTestHarness.forScriptPlugin(
    String pluginDir, {
    TestMode mode = TestMode.mock,
    Map<String, String> config = const {},
    MockProxyHandler? proxyHandler,
    bool verbose = false,
  }) {
    final manifestFile = File('$pluginDir/plugin.json');
    if (!manifestFile.existsSync()) {
      throw ArgumentError('No plugin.json found in $pluginDir');
    }
    final json =
        jsonDecode(manifestFile.readAsStringSync()) as Map<String, dynamic>;
    final manifest = PluginManifest.fromJson(json);

    return PluginTestHarness._(
      manifest: manifest,
      mode: mode,
      pluginDir: pluginDir,
      config: config,
      proxyHandler: proxyHandler,
      verbose: verbose,
    );
  }

  /// Create a harness from a manifest file path (auto-detects runtime type).
  factory PluginTestHarness.fromManifest(
    String manifestPath, {
    TestMode mode = TestMode.mock,
    Map<String, String> config = const {},
    MockProxyHandler? proxyHandler,
    bool verbose = false,
  }) {
    final file = File(manifestPath);
    if (!file.existsSync()) {
      throw ArgumentError('Manifest not found: $manifestPath');
    }
    final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final manifest = PluginManifest.fromJson(json);

    return PluginTestHarness._(
      manifest: manifest,
      mode: mode,
      pluginDir: file.parent.path,
      config: config,
      proxyHandler: proxyHandler,
      verbose: verbose,
    );
  }

  final PluginManifest manifest;
  final TestMode mode;
  final MioPlugin? dartPlugin;
  final String? pluginDir;
  final Map<String, String> config;
  final MockProxyHandler proxyHandler;
  final bool verbose;

  void _log(String msg) {
    if (verbose) stderr.writeln('[harness] $msg');
  }

  // -------------------------------------------------------------------------
  // Manifest Validation
  // -------------------------------------------------------------------------

  /// Validate the plugin manifest structure. Returns a list of issues found.
  List<String> validateManifest() {
    final issues = <String>[];

    if (manifest.id.isEmpty) issues.add('Manifest "id" is empty');
    if (manifest.name.isEmpty) issues.add('Manifest "name" is empty');
    if (manifest.runtime.type.isEmpty) {
      issues.add('Manifest "runtime.type" is empty');
    }

    if (!RegExp(r'^[a-z0-9][a-z0-9\-]*$').hasMatch(manifest.id)) {
      issues.add(
          'Manifest "id" should be kebab-case (got "${manifest.id}")');
    }

    final rt = manifest.runtime;
    if (rt.isScript && rt.entry.isEmpty) {
      issues.add('Script runtime requires an "entry" field');
    }
    if (rt.isHttp && rt.entry.isEmpty) {
      issues.add('HTTP runtime requires an "entry" (base URL) field');
    }

    final validKinds = {'service', 'channel', 'tool'};
    if (!validKinds.contains(manifest.kind)) {
      issues.add(
          'Manifest "kind" should be one of $validKinds (got "${manifest.kind}")');
    }

    // Validate dictionary attributes
    for (final section in ['config', 'input', 'output']) {
      final attrs = section == 'config'
          ? manifest.dictionary.config
          : section == 'input'
              ? manifest.dictionary.input
              : manifest.dictionary.output;
      final names = <String>{};
      for (final attr in attrs) {
        if (attr.name.isEmpty) {
          issues.add('$section attribute has empty "name"');
        }
        if (names.contains(attr.name)) {
          issues.add('Duplicate $section attribute name: "${attr.name}"');
        }
        names.add(attr.name);

        if (attr.type == AvpType.enum_ &&
            (attr.enumValues == null || attr.enumValues!.isEmpty)) {
          issues.add(
              '$section."${attr.name}" is enum type but has no enum_values');
        }

        if (attr.defaultValue != null &&
            attr.type == AvpType.enum_ &&
            attr.enumValues != null &&
            !attr.enumValues!.contains(attr.defaultValue.toString())) {
          issues.add(
              '$section."${attr.name}" default "${attr.defaultValue}" is not in enum_values');
        }
      }
    }

    // Validate test spec if present
    if (manifest.test != null) {
      final testInput = manifest.test!.input;
      final inputErrors = manifest.dictionary.validateInput(testInput);
      for (final e in inputErrors) {
        issues.add('Test spec input validation: $e');
      }
    }

    _log('Manifest validation: ${issues.isEmpty ? "PASS" : "${issues.length} issues"}');
    return issues;
  }

  // -------------------------------------------------------------------------
  // Config Validation
  // -------------------------------------------------------------------------

  /// Validate a config map against the dictionary. Returns errors.
  List<String> validateConfig([Map<String, dynamic>? configOverride]) {
    final cfg = configOverride ??
        config.map((k, v) => MapEntry(k, v as dynamic));
    return manifest.dictionary.validateConfig(cfg);
  }

  // -------------------------------------------------------------------------
  // Input Validation
  // -------------------------------------------------------------------------

  /// Validate an input map against the dictionary. Returns errors.
  List<String> validateInput(Map<String, dynamic> input) {
    return manifest.dictionary.validateInput(input);
  }

  // -------------------------------------------------------------------------
  // Execute
  // -------------------------------------------------------------------------

  /// Execute the plugin with the given input and config.
  ///
  /// For Dart plugins, calls [MioPlugin.execute] directly.
  /// For script plugins, spawns the subprocess and communicates via JSON-RPC.
  /// In mock mode, proxy_request calls are intercepted by [proxyHandler].
  /// In live mode, proxy_request calls make real HTTP calls.
  Future<TestResult> executeWith({
    required Map<String, dynamic> input,
    Map<String, String>? configOverride,
  }) async {
    final effectiveConfig = configOverride ?? config;
    final stopwatch = Stopwatch()..start();

    // Validate input first
    final inputErrors = manifest.dictionary.validateInput(input);
    if (inputErrors.isNotEmpty) {
      stopwatch.stop();
      return TestResult(
        name: 'execute',
        passed: false,
        message: 'Input validation failed: ${inputErrors.join("; ")}',
        durationMs: stopwatch.elapsedMilliseconds,
      );
    }

    final effectiveInput = manifest.dictionary.applyDefaults(input);

    try {
      PluginResult result;

      if (dartPlugin != null) {
        result = await dartPlugin!.execute(
          input: effectiveInput,
          config: effectiveConfig,
        );
      } else if (manifest.runtime.isScript && pluginDir != null) {
        final runner = ScriptTestRunner(
          manifest: manifest,
          pluginDir: pluginDir!,
          config: effectiveConfig,
          proxyHandler: mode == TestMode.mock ? proxyHandler : null,
          verbose: verbose,
        );
        result = await runner.execute(effectiveInput);
      } else {
        stopwatch.stop();
        return TestResult(
          name: 'execute',
          passed: false,
          message: 'No Dart plugin instance or script runtime available',
          durationMs: stopwatch.elapsedMilliseconds,
        );
      }

      stopwatch.stop();

      // Validate output against dictionary
      final outputWarnings = _validateOutput(result.data);

      return TestResult(
        name: 'execute',
        passed: result.ok,
        message: result.ok
            ? 'Execution succeeded${outputWarnings.isNotEmpty ? " (output warnings: ${outputWarnings.join("; ")})" : ""}'
            : 'Execution failed: ${result.error ?? "unknown error"}',
        durationMs: stopwatch.elapsedMilliseconds,
        data: result.data,
        outputWarnings: outputWarnings,
      );
    } catch (e) {
      stopwatch.stop();
      return TestResult(
        name: 'execute',
        passed: false,
        message: 'Exception during execution: $e',
        durationMs: stopwatch.elapsedMilliseconds,
      );
    }
  }

  /// Test connectivity using the plugin's testConnection method or test spec.
  Future<TestResult> testConnection({
    Map<String, String>? configOverride,
  }) async {
    final effectiveConfig = configOverride ?? config;
    final stopwatch = Stopwatch()..start();

    try {
      PluginResult result;

      if (dartPlugin != null) {
        result = await dartPlugin!.testConnection(config: effectiveConfig);
      } else if (manifest.runtime.isScript && pluginDir != null) {
        if (manifest.test == null) {
          stopwatch.stop();
          return TestResult(
            name: 'test_connection',
            passed: true,
            message: 'No test spec defined; skipped',
            durationMs: stopwatch.elapsedMilliseconds,
          );
        }
        final runner = ScriptTestRunner(
          manifest: manifest,
          pluginDir: pluginDir!,
          config: effectiveConfig,
          proxyHandler: mode == TestMode.mock ? proxyHandler : null,
          verbose: verbose,
        );
        result = await runner.execute(manifest.test!.input);
      } else {
        stopwatch.stop();
        return TestResult(
          name: 'test_connection',
          passed: false,
          message: 'No plugin instance or script runtime available',
          durationMs: stopwatch.elapsedMilliseconds,
        );
      }

      stopwatch.stop();
      return TestResult(
        name: 'test_connection',
        passed: result.ok,
        message: result.ok
            ? 'Connection test passed'
            : 'Connection test failed: ${result.error ?? "unknown"}',
        durationMs: stopwatch.elapsedMilliseconds,
        data: result.data,
      );
    } catch (e) {
      stopwatch.stop();
      return TestResult(
        name: 'test_connection',
        passed: false,
        message: 'Exception during test: $e',
        durationMs: stopwatch.elapsedMilliseconds,
      );
    }
  }

  /// Run the test spec from plugin.json.
  Future<TestResult> runTestSpec({
    Map<String, String>? configOverride,
  }) async {
    if (manifest.test == null) {
      return TestResult(
        name: 'test_spec',
        passed: true,
        message: 'No test spec defined in manifest; skipped',
        durationMs: 0,
      );
    }

    final result = await executeWith(
      input: manifest.test!.input,
      configOverride: configOverride,
    );

    final expectOk = manifest.test!.expectOk;
    final matchesExpectation = result.passed == expectOk;

    return TestResult(
      name: 'test_spec',
      passed: matchesExpectation,
      message: matchesExpectation
          ? 'Test spec passed (expected ok=$expectOk, got ok=${result.passed})'
          : 'Test spec failed: expected ok=$expectOk but got ok=${result.passed}. ${result.message}',
      durationMs: result.durationMs,
      data: result.data,
      outputWarnings: result.outputWarnings,
    );
  }

  // -------------------------------------------------------------------------
  // Run All
  // -------------------------------------------------------------------------

  /// Run all validation and test steps, returning a complete report.
  Future<TestReport> runAll({
    Map<String, String>? configOverride,
    Map<String, dynamic>? customInput,
  }) async {
    _log('Starting full test run for "${manifest.id}" in $mode mode');
    final results = <TestResult>[];

    // 1. Manifest validation
    final manifestIssues = validateManifest();
    results.add(TestResult(
      name: 'manifest_validation',
      passed: manifestIssues.isEmpty,
      message: manifestIssues.isEmpty
          ? 'Manifest is valid'
          : 'Manifest issues: ${manifestIssues.join("; ")}',
      durationMs: 0,
    ));

    // 2. Config validation
    final configErrors = validateConfig();
    results.add(TestResult(
      name: 'config_validation',
      passed: configErrors.isEmpty,
      message: configErrors.isEmpty
          ? 'Config is valid (${config.length} fields)'
          : 'Config errors: ${configErrors.join("; ")}',
      durationMs: 0,
    ));

    // 3. Test spec execution
    results.add(await runTestSpec(configOverride: configOverride));

    // 4. Custom input execution (if provided)
    if (customInput != null) {
      results.add(await executeWith(
        input: customInput,
        configOverride: configOverride,
      ));
    }

    // 5. Connection test
    results.add(await testConnection(configOverride: configOverride));

    final report = TestReport(
      pluginId: manifest.id,
      pluginVersion: manifest.version,
      mode: mode,
      results: results,
      timestamp: DateTime.now().toUtc(),
    );

    _log('Test run complete: ${report.passCount}/${report.totalCount} passed');
    return report;
  }

  // -------------------------------------------------------------------------
  // Output Validation (advisory, not blocking)
  // -------------------------------------------------------------------------

  List<String> _validateOutput(Map<String, dynamic> data) {
    final warnings = <String>[];
    for (final attr in manifest.dictionary.output) {
      if (attr.required && !data.containsKey(attr.name)) {
        warnings.add('Missing expected output: "${attr.name}"');
      }
    }
    for (final key in data.keys) {
      final defined =
          manifest.dictionary.output.any((a) => a.name == key);
      if (!defined) {
        warnings.add('Undocumented output field: "$key"');
      }
    }
    return warnings;
  }
}
