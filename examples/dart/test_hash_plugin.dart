// Copyright (c) 2026 Octal Networks, Inc. All rights reserved.
// Author: Robert Saunders
// Version: 1.0.0

import 'package:mio_plugin_sdk/mio_plugin_sdk.dart';
import 'hash_plugin.dart';

/// Test the Hash Generator plugin using the MIO test harness.
///
/// Run: dart run examples/dart/test_hash_plugin.dart
void main() async {
  final plugin = HashPlugin();
  final harness = PluginTestHarness.forDartPlugin(plugin);

  print('Testing ${plugin.id} v${plugin.version}\n');

  // 1. Validate manifest
  final issues = harness.validateManifest();
  _check('Manifest validation', issues.isEmpty,
      issues.isEmpty ? 'Valid' : issues.join('; '));

  // 2. Run test spec from plugin.json
  final specResult = await harness.runTestSpec();
  _check('Test spec', specResult.passed, specResult.message);

  // 3. Execute with known input and verify output
  final sha256Result = await harness.executeWith(
    input: {'text': 'hello', 'algorithm': 'sha256'},
  );
  _check('SHA-256 execute', sha256Result.passed, sha256Result.message);
  _check(
    'SHA-256 hash value',
    sha256Result.data['hash'] ==
        '2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824',
    'Got: ${sha256Result.data['hash']}',
  );

  // 4. Execute with MD5
  final md5Result = await harness.executeWith(
    input: {'text': 'hello', 'algorithm': 'md5'},
  );
  _check('MD5 execute', md5Result.passed, md5Result.message);
  _check(
    'MD5 hash value',
    md5Result.data['hash'] == '5d41402abc4b2a76b9719d911017c592',
    'Got: ${md5Result.data['hash']}',
  );

  // 5. Verify defaults are applied (algorithm defaults to sha256)
  final defaultResult = await harness.executeWith(
    input: {'text': 'test'},
  );
  _check('Default algorithm applied', defaultResult.passed,
      'Algorithm: ${defaultResult.data['algorithm']}');
  _check('Default is sha256', defaultResult.data['algorithm'] == 'sha256',
      'Got: ${defaultResult.data['algorithm']}');

  // 6. Verify input_length output
  _check('Input length correct', defaultResult.data['input_length'] == 4,
      'Got: ${defaultResult.data['input_length']}');

  // 7. Full report
  final report = await harness.runAll(
    customInput: {'text': 'full-report-test'},
  );
  print(report);

  if (report.allPassed) {
    print('All tests passed.');
  } else {
    print('FAILURES detected.');
    throw Exception('${report.failCount} test(s) failed');
  }
}

void _check(String name, bool passed, String detail) {
  final icon = passed ? 'PASS' : 'FAIL';
  print('  [$icon] $name — $detail');
  if (!passed) throw Exception('Test failed: $name — $detail');
}
