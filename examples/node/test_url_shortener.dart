// Copyright (c) 2026 Octal Networks, Inc. All rights reserved.
// Author: Robert Saunders
// Version: 1.0.0

import 'package:mio_plugin_sdk/mio_plugin_sdk.dart';

/// Test the URL Shortener (Node.js) plugin using the MIO test harness.
///
/// Mock mode: dart run examples/node/test_url_shortener.dart
/// Live mode: dart run examples/node/test_url_shortener.dart --live API_TOKEN
void main(List<String> args) async {
  final isLive = args.contains('--live');
  final apiToken = args.where((a) => !a.startsWith('--')).firstOrNull ?? '';

  if (isLive && apiToken.isEmpty) {
    print('Live mode requires an API token argument:');
    print('  dart run examples/node/test_url_shortener.dart --live YOUR_TOKEN');
    return;
  }

  // Set up mock proxy with canned TinyURL response
  final proxy = MockProxyHandler()
    ..whenUrl(
      contains: 'tinyurl.com',
      respond: MockProxyResponse.json({
        'data': {
          'tiny_url': 'https://tinyurl.com/mock123',
          'url': 'https://example.com',
        },
        'code': 0,
        'errors': [],
      }),
    );

  final harness = PluginTestHarness.forScriptPlugin(
    'examples/node',
    mode: isLive ? TestMode.live : TestMode.mock,
    config: {
      'api_token': isLive ? apiToken : 'mock-token-abc',
      'default_domain': 'tinyurl.com',
    },
    proxyHandler: proxy,
  );

  print(
      'Testing example-url-shortener (Node.js) in ${isLive ? "LIVE" : "MOCK"} mode\n');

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
    input: {'url': 'https://example.com/long/path/to/page'},
  );
  _check('Execute', result.passed, result.message);

  if (result.passed) {
    print('    Short URL:    ${result.data['short_url']}');
    print('    Original URL: ${result.data['original_url']}');
  }

  // 4. Verify proxy interactions (mock mode only)
  if (!isLive) {
    _check('Proxy called', proxy.hasCalls, '${proxy.callCount} call(s)');
    _check('Called TinyURL API', proxy.calledUrlContaining('tinyurl.com'),
        'URL match');
    _check('Requested api_token secret', proxy.requestedSecret('api_token'),
        'Secret injection');

    // Verify POST method was used
    final call = proxy.calls.first;
    _check('Used POST method', call.method == 'POST', 'Method: ${call.method}');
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
