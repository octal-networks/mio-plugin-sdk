// Copyright (c) 2026 Octal Networks, Inc. All rights reserved.
// Author: Robert Saunders
// Version: 1.0.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../mio_plugin.dart';
import '../plugin_manifest.dart';
import 'mock_proxy_handler.dart';

/// Spawns a script plugin subprocess and communicates via JSON-RPC over
/// stdin/stdout.
///
/// Intercepts `proxy_request` calls and routes them through the
/// [MockProxyHandler] (mock mode) or makes real HTTP calls (live mode,
/// when proxyHandler is null).
class ScriptTestRunner {
  ScriptTestRunner({
    required this.manifest,
    required this.pluginDir,
    this.config = const {},
    this.proxyHandler,
    this.verbose = false,
    this.timeoutSeconds = 30,
  });

  final PluginManifest manifest;
  final String pluginDir;
  final Map<String, String> config;

  /// If non-null, proxy_request calls are intercepted (mock mode).
  /// If null, proxy_request calls make real HTTP calls (live mode).
  final MockProxyHandler? proxyHandler;

  final bool verbose;
  final int timeoutSeconds;

  void _log(String msg) {
    if (verbose) stderr.writeln('[script-runner] $msg');
  }

  /// Execute the plugin with the given input and return the result.
  Future<PluginResult> execute(Map<String, dynamic> input) async {
    final rt = manifest.runtime;
    if (!rt.isScript) {
      return PluginResult.failure('Not a script runtime: ${rt.type}');
    }

    final interpreter = rt.scriptInterpreter;
    final entry = rt.entry;
    final fullPath = '$pluginDir/$entry';

    if (!File(fullPath).existsSync()) {
      return PluginResult.failure('Script not found: $fullPath');
    }

    _log('Spawning: $interpreter $entry (in $pluginDir)');

    final process = await Process.start(
      interpreter,
      [entry],
      workingDirectory: pluginDir,
    );

    // Capture stderr for debug output
    final stderrBuf = StringBuffer();
    process.stderr.transform(utf8.decoder).listen((data) {
      stderrBuf.write(data);
      if (verbose) stderr.write('[plugin:stderr] $data');
    });

    // Set up line-based communication on stdout
    final stdoutLines = process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter());

    // Send the execute request
    final executeMsg = jsonEncode({
      'jsonrpc': '2.0',
      'id': 1,
      'method': 'execute',
      'params': input,
    });

    _log('Sending: $executeMsg');
    process.stdin.writeln(executeMsg);

    try {
      final result = await _processConversation(
        process: process,
        stdoutLines: stdoutLines,
      ).timeout(Duration(seconds: timeoutSeconds));

      // Wait for process to exit
      final exitCode = await process.exitCode
          .timeout(const Duration(seconds: 5), onTimeout: () {
        process.kill();
        return -1;
      });

      _log('Process exited with code $exitCode');

      if (stderrBuf.isNotEmpty) {
        _log('Plugin stderr: $stderrBuf');
      }

      return result;
    } on TimeoutException {
      process.kill();
      return PluginResult.failure(
          'Script timed out after ${timeoutSeconds}s');
    } catch (e) {
      process.kill();
      return PluginResult.failure('Script execution error: $e');
    }
  }

  /// Process the JSON-RPC conversation, handling proxy_request calls
  /// until we get the final execute result.
  Future<PluginResult> _processConversation({
    required Process process,
    required Stream<String> stdoutLines,
  }) async {
    await for (final line in stdoutLines) {
      if (line.trim().isEmpty) continue;

      _log('Received: $line');

      Map<String, dynamic> msg;
      try {
        msg = jsonDecode(line) as Map<String, dynamic>;
      } catch (e) {
        _log('Invalid JSON from plugin: $line');
        continue;
      }

      // Check if this is a proxy_request call from the plugin
      if (msg.containsKey('method') && msg['method'] == 'proxy_request') {
        final rpcId = msg['id'];
        final params = msg['params'] as Map<String, dynamic>? ?? {};

        _log('Intercepted proxy_request: ${params['method']} ${params['url']}');

        Map<String, dynamic> proxyResult;
        if (proxyHandler != null) {
          proxyResult = await proxyHandler!.handle(params);
        } else {
          // Live mode: real HTTP call with secret injection
          final liveProxy = MockProxyHandler();
          proxyResult = await liveProxy.handle(
            params,
            liveMode: true,
            secrets: config,
          );
        }

        // Send the proxy response back to the plugin
        final response = jsonEncode({
          'jsonrpc': '2.0',
          'id': rpcId,
          'result': proxyResult,
        });

        _log('Sending proxy response: $response');
        process.stdin.writeln(response);
        continue;
      }

      // Check if this is the final result (has 'result' or 'error' at top level)
      if (msg.containsKey('result')) {
        final result = msg['result'];
        if (result is Map<String, dynamic>) {
          return PluginResult.fromJson(result);
        }
        return PluginResult(ok: true, data: {'raw': result});
      }

      if (msg.containsKey('error')) {
        final error = msg['error'];
        final message = error is Map ? error['message'] as String? : '$error';
        return PluginResult.failure(message ?? 'Unknown RPC error');
      }
    }

    return PluginResult.failure('Plugin process ended without returning a result');
  }
}
