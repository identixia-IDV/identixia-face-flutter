import 'dart:convert';

import 'package:flutter/services.dart';

class IdentixiaFaceSdk {
  static const _channel = MethodChannel('identixia_facesdk');

  Future<void> open(Map<String, Object?> config) {
    return _channel.invokeMethod('open', jsonEncode(config));
  }

  Future<Map<String, Object?>> execute(Map<String, Object?> request, Map<String, Uint8List> parts) async {
    final text = await _channel.invokeMethod<String>('execute', {
      'request': jsonEncode(request),
      'parts': parts,
    });
    return jsonDecode(text ?? '{}') as Map<String, Object?>;
  }

  Future<void> activate(String license) {
    return _channel.invokeMethod('activate', license);
  }

  Future<void> close() => _channel.invokeMethod('close');
}
