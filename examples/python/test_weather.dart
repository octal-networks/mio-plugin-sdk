// Copyright (c) 2026 Octal Networks, Inc. All rights reserved.
// Author: Robert Saunders
// Version: 1.0.0

import 'package:mio_plugin_sdk/mio_plugin_sdk.dart';

/// Test the Weather Lookup (Python) plugin using the MIO test harness.
///
/// Mock mode: dart run examples/python/test_weather.dart
/// Live mode: dart run examples/python/test_weather.dart --live API_KEY
void main(List<String> args) async {
  final isLive = args.contains('--live');
  final apiKey = args.where((a) => !a.startsWith('--')).firstOrNull ?? '';

  if (isLive && apiKey.isEmpty) {
    print('Live mode requires an API key argument:');
    print('  dart run examples/python/test_weather.dart --live YOUR_API_KEY');
    return;
  }

  // Set up mock proxy with canned weather data
  final proxy = MockProxyHandler()
    ..whenUrl(
      contains: 'openweathermap.org',
      respond: MockProxyResponse.json({
        'main': {'temp': 18, 'humidity': 72},
        'weather': [
          {'main': 'Clouds', 'description': 'overcast clouds'}
        ],
        'name': 'London',
      }),
    );

  final harness = PluginTestHarness.forScriptPlugin(
    'examples/python',
    mode: isLive ? TestMode.live : TestMode.mock,
    config: {'api_key': isLive ? apiKey : 'mock-key-12345'},
    proxyHandler: proxy,
  );

  print('Testing example-weather (Python) in ${isLive ? "LIVE" : "MOCK"} mode\n');

  // 1. Validate manifest
  final issues = harness.validateManifest();
  _check('Manifest validation', issues.isEmpty,
      issues.isEmpty ? 'Valid' : issues.join('; '));

  // 2. Validate config
  final configErrors = harness.validateConfig();
  _check('Config validation', configErrors.isEmpty,
      configErrors.isEmpty ? 'Valid' : configErrors.join('; '));

  // 3. Execute with test input
  final result = await harness.executeWith(
    input: {'city': 'London', 'units': 'metric'},
  );
  _check('Execute', result.passed, result.message);

  if (result.passed) {
    print('    Temperature: ${result.data['temperature']}');
    print('    Condition:   ${result.data['condition']}');
    print('    City:        ${result.data['city']}');
  }

  // 4. Verify proxy interactions (mock mode only)
  if (!isLive) {
    _check('Proxy called', proxy.hasCalls, '${proxy.callCount} call(s)');
    _check('Called weather API', proxy.calledUrlContaining('openweathermap.org'),
        'URL match');
    _check('Requested api_key secret', proxy.requestedSecret('api_key'),
        'Secret injection');
  }

  // 5. Full report
  final report = await harness.runAll();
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
