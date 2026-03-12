// Copyright (c) 2026 Octal Networks, Inc. All rights reserved.
// Author: Robert Saunders
// Version: 1.0.0

import 'plugin_test_harness.dart';

/// Result of a single test step.
class TestResult {
  const TestResult({
    required this.name,
    required this.passed,
    required this.message,
    required this.durationMs,
    this.data = const {},
    this.outputWarnings = const [],
  });

  final String name;
  final bool passed;
  final String message;
  final int durationMs;
  final Map<String, dynamic> data;
  final List<String> outputWarnings;

  Map<String, dynamic> toJson() => {
        'name': name,
        'passed': passed,
        'message': message,
        'duration_ms': durationMs,
        if (data.isNotEmpty) 'data': data,
        if (outputWarnings.isNotEmpty) 'output_warnings': outputWarnings,
      };

  @override
  String toString() {
    final icon = passed ? 'PASS' : 'FAIL';
    final dur = durationMs > 0 ? ' (${durationMs}ms)' : '';
    return '  [$icon] $name$dur — $message';
  }
}

/// Aggregate report from a full test run.
class TestReport {
  const TestReport({
    required this.pluginId,
    required this.pluginVersion,
    required this.mode,
    required this.results,
    required this.timestamp,
  });

  final String pluginId;
  final String pluginVersion;
  final TestMode mode;
  final List<TestResult> results;
  final DateTime timestamp;

  int get totalCount => results.length;
  int get passCount => results.where((r) => r.passed).length;
  int get failCount => results.where((r) => !r.passed).length;
  bool get allPassed => failCount == 0;

  Map<String, dynamic> toJson() => {
        'plugin_id': pluginId,
        'plugin_version': pluginVersion,
        'mode': mode.name,
        'timestamp': timestamp.toIso8601String(),
        'summary': {
          'total': totalCount,
          'passed': passCount,
          'failed': failCount,
          'all_passed': allPassed,
        },
        'results': results.map((r) => r.toJson()).toList(),
      };

  @override
  String toString() {
    final buf = StringBuffer();
    buf.writeln('');
    buf.writeln('╔══════════════════════════════════════════════════╗');
    buf.writeln('║  MIO Plugin Test Report                         ║');
    buf.writeln('╠══════════════════════════════════════════════════╣');
    buf.writeln('║  Plugin:  $pluginId v$pluginVersion');
    buf.writeln('║  Mode:    ${mode.name}');
    buf.writeln('║  Time:    $timestamp');
    buf.writeln('╠══════════════════════════════════════════════════╣');
    for (final r in results) {
      buf.writeln(r);
    }
    buf.writeln('╠══════════════════════════════════════════════════╣');
    final status = allPassed ? 'ALL PASSED' : '$failCount FAILED';
    buf.writeln('║  Result:  $passCount/$totalCount passed — $status');
    buf.writeln('╚══════════════════════════════════════════════════╝');
    return buf.toString();
  }
}
