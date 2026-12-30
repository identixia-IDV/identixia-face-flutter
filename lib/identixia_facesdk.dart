import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'identixia_facesdk_ffi.dart';

class IdentixiaFaceSdk {
  static const _channel = MethodChannel('identixia_facesdk');
  IdentixiaFaceSdkFfi? _desktop;

  bool get _ffi => !kIsWeb && (Platform.isMacOS || Platform.isWindows || Platform.isLinux);

  IdentixiaFaceSdkFfi get _native => _desktop ??= IdentixiaFaceSdkFfi();

  Future<void> open(Map<String, Object?> config) {
    if (_ffi) return _native.open(config);
    return _channel.invokeMethod('open', jsonEncode(config));
  }

  Future<Map<String, Object?>> execute(Map<String, Object?> request, Map<String, Uint8List> parts) async {
    if (_ffi) return _native.execute(request, parts);
    final text = await _channel.invokeMethod<String>('execute', {
      'request': jsonEncode(request),
      'parts': parts,
    });
    return jsonDecode(text ?? '{}') as Map<String, Object?>;
  }

  Future<void> activate(String license) {
    if (_ffi) return _native.activate(license);
    return _channel.invokeMethod('activate', license);
  }

  Future<void> close() {
    if (_ffi) return _native.close();
    return _channel.invokeMethod('close');
  }
}
