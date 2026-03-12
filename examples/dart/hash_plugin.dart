// Copyright (c) 2026 Octal Networks, Inc. All rights reserved.
// Author: Robert Saunders
// Version: 1.0.0
//
// Example MIO Plugin: Hash Generator (Dart)
//
// Demonstrates implementing MioPlugin directly in Dart.
// This plugin has no config (no API keys needed) and computes
// cryptographic hashes locally.

import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:mio_plugin_sdk/mio_plugin_sdk.dart';

class HashPlugin extends MioPlugin {
  @override
  String get id => 'example-hash';

  @override
  String get version => '1.0.0';

  @override
  PluginManifest get manifest => PluginManifest(
        id: id,
        name: 'Hash Generator',
        version: version,
        vendor: 'Octal Networks',
        kind: 'tool',
        description: 'Generate cryptographic hashes from text input',
        runtime: const PluginRuntime(type: 'dart'),
        dictionary: const AvpDictionary(
          config: [],
          input: [
            AvpAttribute(
              name: 'text',
              type: AvpType.string,
              required: true,
              label: 'Input Text',
              hint: 'Hello, world!',
              description: 'The text to hash',
            ),
            AvpAttribute(
              name: 'algorithm',
              type: AvpType.enum_,
              label: 'Algorithm',
              defaultValue: 'sha256',
              enumValues: ['sha256', 'sha1', 'md5'],
              description: 'Hash algorithm to use',
            ),
          ],
          output: [
            AvpAttribute(
              name: 'hash',
              type: AvpType.string,
              label: 'Hash',
              description: 'Hex-encoded hash of the input text',
            ),
            AvpAttribute(
              name: 'algorithm',
              type: AvpType.string,
              label: 'Algorithm Used',
            ),
            AvpAttribute(
              name: 'input_length',
              type: AvpType.integer,
              label: 'Input Length',
            ),
          ],
        ),
      );

  @override
  Future<PluginResult> execute({
    required Map<String, dynamic> input,
    required Map<String, String> config,
  }) async {
    final text = input['text'] as String? ?? '';
    final algo = input['algorithm'] as String? ?? 'sha256';
    final bytes = utf8.encode(text);

    String hashHex;
    switch (algo) {
      case 'md5':
        hashHex = md5.convert(bytes).toString();
        break;
      case 'sha1':
        hashHex = sha1.convert(bytes).toString();
        break;
      case 'sha256':
      default:
        hashHex = sha256.convert(bytes).toString();
    }

    return PluginResult(
      ok: true,
      data: {
        'hash': hashHex,
        'algorithm': algo,
        'input_length': text.length,
      },
    );
  }

  @override
  Future<PluginResult> testConnection({
    required Map<String, String> config,
  }) async {
    final result = await execute(
      input: {'text': 'test', 'algorithm': 'sha256'},
      config: config,
    );
    return result;
  }
}
