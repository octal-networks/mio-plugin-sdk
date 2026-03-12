// Copyright (c) 2026 Octal Networks, Inc. All rights reserved.
// Author: Robert Saunders
// Version: 1.0.0

import 'dart:convert';
import 'dart:io';

/// A canned response for a proxy_request call.
class MockProxyResponse {
  const MockProxyResponse({
    this.status = 200,
    this.body = '{}',
    this.headers = const {'content-type': 'application/json'},
  });

  final int status;
  final String body;
  final Map<String, String> headers;

  /// Convenience: create a JSON success response.
  factory MockProxyResponse.json(Map<String, dynamic> data, {int status = 200}) {
    return MockProxyResponse(
      status: status,
      body: jsonEncode(data),
    );
  }

  /// Convenience: create an error response.
  factory MockProxyResponse.error(int status, String message) {
    return MockProxyResponse(
      status: status,
      body: jsonEncode({'error': message}),
    );
  }

  Map<String, dynamic> toRpcResult() => {
        'status': status,
        'body': body,
        'headers': headers,
      };
}

/// Records a proxy_request call made by a script plugin.
class ProxyCall {
  const ProxyCall({
    required this.url,
    required this.method,
    required this.headers,
    required this.injectSecret,
    this.injectHeader,
    this.body,
  });

  final String url;
  final String method;
  final Map<String, String> headers;
  final String injectSecret;
  final String? injectHeader;
  final String? body;

  @override
  String toString() => '$method $url (secret: $injectSecret)';
}

/// Intercepts proxy_request JSON-RPC calls from script plugins.
///
/// In mock mode, returns canned responses without making real HTTP calls.
/// Records all calls for later assertion.
///
/// ```dart
/// final proxy = MockProxyHandler()
///   ..whenUrl(contains: 'weather', respond: MockProxyResponse.json({
///     'main': {'temp': 22, 'humidity': 65},
///     'weather': [{'main': 'Clear'}],
///   }));
/// ```
class MockProxyHandler {
  final List<ProxyCall> calls = [];
  final List<_UrlMatcher> _matchers = [];
  MockProxyResponse _defaultResponse = const MockProxyResponse();

  /// Set the default response for unmatched URLs.
  void setDefault(MockProxyResponse response) {
    _defaultResponse = response;
  }

  /// Register a canned response for URLs matching a pattern.
  void whenUrl({
    String? contains,
    String? startsWith,
    RegExp? matches,
    required MockProxyResponse respond,
  }) {
    _matchers.add(_UrlMatcher(
      contains: contains,
      startsWith: startsWith,
      pattern: matches,
      response: respond,
    ));
  }

  /// Clear all recorded calls and registered matchers.
  void reset() {
    calls.clear();
    _matchers.clear();
    _defaultResponse = const MockProxyResponse();
  }

  /// Handle a proxy_request JSON-RPC call. Returns the RPC result map.
  ///
  /// If [liveMode] is true, makes a real HTTP call instead of returning
  /// canned responses. The [secrets] map provides decrypted config values
  /// for header injection.
  Future<Map<String, dynamic>> handle(
    Map<String, dynamic> params, {
    bool liveMode = false,
    Map<String, String> secrets = const {},
  }) async {
    final url = params['url'] as String? ?? '';
    final method = (params['method'] as String? ?? 'GET').toUpperCase();
    final rawHeaders = params['headers'] as Map<String, dynamic>? ?? {};
    final headers =
        rawHeaders.map((k, v) => MapEntry(k.toString(), v.toString()));
    final injectSecret = params['inject_secret'] as String? ?? '';
    final injectHeader = params['inject_header'] as String?;
    final body = params['body'] as String?;

    calls.add(ProxyCall(
      url: url,
      method: method,
      headers: headers,
      injectSecret: injectSecret,
      injectHeader: injectHeader,
      body: body,
    ));

    if (liveMode) {
      return _liveRequest(
        url: url,
        method: method,
        headers: headers,
        injectSecret: injectSecret,
        injectHeader: injectHeader,
        body: body,
        secrets: secrets,
      );
    }

    // Mock mode: find matching response
    for (final m in _matchers) {
      if (m.matches(url)) {
        return m.response.toRpcResult();
      }
    }
    return _defaultResponse.toRpcResult();
  }

  /// Make a real HTTP request with secret injection.
  Future<Map<String, dynamic>> _liveRequest({
    required String url,
    required String method,
    required Map<String, String> headers,
    required String injectSecret,
    String? injectHeader,
    String? body,
    required Map<String, String> secrets,
  }) async {
    final client = HttpClient();
    try {
      // Inject the secret into the specified header
      if (injectSecret.isNotEmpty && secrets.containsKey(injectSecret)) {
        final headerName = injectHeader ?? 'Authorization';
        final secretValue = secrets[injectSecret]!;
        if (headerName.toLowerCase() == 'authorization' &&
            !secretValue.startsWith('Bearer ')) {
          headers[headerName] = 'Bearer $secretValue';
        } else {
          headers[headerName] = secretValue;
        }
      }

      final uri = Uri.parse(url);
      late HttpClientRequest request;

      switch (method) {
        case 'GET':
          request = await client.getUrl(uri);
          break;
        case 'POST':
          request = await client.postUrl(uri);
          break;
        case 'PUT':
          request = await client.putUrl(uri);
          break;
        case 'DELETE':
          request = await client.deleteUrl(uri);
          break;
        default:
          request = await client.getUrl(uri);
      }

      headers.forEach((k, v) => request.headers.set(k, v));
      if (body != null) request.write(body);

      final response = await request.close();
      final responseBody = await response.transform(utf8.decoder).join();
      final responseHeaders = <String, String>{};
      response.headers.forEach((name, values) {
        responseHeaders[name] = values.join(', ');
      });

      return {
        'status': response.statusCode,
        'body': responseBody,
        'headers': responseHeaders,
      };
    } finally {
      client.close();
    }
  }

  // -------------------------------------------------------------------------
  // Assertions
  // -------------------------------------------------------------------------

  /// Assert that at least one proxy call was made.
  bool get hasCalls => calls.isNotEmpty;

  /// Assert that a call was made to a URL containing [substring].
  bool calledUrlContaining(String substring) =>
      calls.any((c) => c.url.contains(substring));

  /// Assert that a specific secret was requested.
  bool requestedSecret(String secretName) =>
      calls.any((c) => c.injectSecret == secretName);

  /// Number of proxy calls recorded.
  int get callCount => calls.length;
}

class _UrlMatcher {
  const _UrlMatcher({
    this.contains,
    this.startsWith,
    this.pattern,
    required this.response,
  });

  final String? contains;
  final String? startsWith;
  final RegExp? pattern;
  final MockProxyResponse response;

  bool matches(String url) {
    if (contains != null && url.contains(contains!)) return true;
    if (startsWith != null && url.startsWith(startsWith!)) return true;
    if (pattern != null && pattern!.hasMatch(url)) return true;
    return false;
  }
}
