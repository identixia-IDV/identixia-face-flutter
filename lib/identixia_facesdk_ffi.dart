import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

/// Desktop Flutter talks to the same C ABI as the service and the desktop apps.
class IdentixiaFaceSdkFfi {
  IdentixiaFaceSdkFfi() : _lib = _Native.open() {
    if (_lib.abi() >> 16 != 1) {
      throw StateError('ABI major is not 1');
    }
  }

  final _Native _lib;
  final Map<String, Pointer<Void>> _contexts = {};
  Pointer<Void> _ctx = nullptr;

  Future<void> open(Map<String, Object?> config) async {
    final pipeline = (config['pipeline'] as String?) ?? 'default';
    final existing = _contexts[pipeline];
    if (existing != null) {
      _ctx = existing;
      return;
    }
    final opened = _lib.create(jsonEncode(config));
    _contexts[pipeline] = opened;
    _ctx = opened;
  }

  Future<Map<String, Object?>> execute(Map<String, Object?> request, Map<String, Uint8List> parts) async {
    if (_ctx == nullptr) throw StateError('context is not open');
    return jsonDecode(_lib.execute(_ctx, jsonEncode(request), parts)) as Map<String, Object?>;
  }

  Future<void> activate(String license) async {
    if (_lib.activate(license) != 0) {
      throw StateError('The license was not accepted.');
    }
  }

  Future<void> close() async {
    for (final ctx in _contexts.values) {
      _lib.destroy(ctx);
    }
    _contexts.clear();
    _ctx = nullptr;
  }
}

final class IxBytes extends Struct {
  external Pointer<Uint8> ptr;
  @Uint64()
  external int len;
}

final class IxPart extends Struct {
  external IxBytes name;
  external IxBytes data;
}

final class IxRequest extends Struct {
  @Uint32()
  external int structSize;
  @Uint32()
  external int pad;
  external IxBytes json;
  external Pointer<IxPart> parts;
  @Uint64()
  external int partCount;
}

typedef _CreateNative = Int32 Function(Pointer<IxRequest>, Pointer<Pointer<Void>>, Pointer<Pointer<Void>>);
typedef _CreateDart = int Function(Pointer<IxRequest>, Pointer<Pointer<Void>>, Pointer<Pointer<Void>>);
typedef _ExecuteNative = Int32 Function(Pointer<Void>, Pointer<IxRequest>, Pointer<Pointer<Void>>);
typedef _ExecuteDart = int Function(Pointer<Void>, Pointer<IxRequest>, Pointer<Pointer<Void>>);
typedef _JsonNative = IxBytes Function(Pointer<Void>);
typedef _JsonDart = IxBytes Function(Pointer<Void>);
typedef _ReleaseNative = Void Function(Pointer<Void>);
typedef _ReleaseDart = void Function(Pointer<Void>);
typedef _DestroyNative = Void Function(Pointer<Void>);
typedef _DestroyDart = void Function(Pointer<Void>);
typedef _ActivateNative = Int32 Function(Pointer<Utf8>);
typedef _ActivateDart = int Function(Pointer<Utf8>);

class _Native {
  _Native(DynamicLibrary lib)
      : abi = lib.lookupFunction<Uint32 Function(), int Function()>('ix_face_abi_version'),
        _create = lib.lookupFunction<_CreateNative, _CreateDart>('ix_face_create'),
        _execute = lib.lookupFunction<_ExecuteNative, _ExecuteDart>('ix_face_execute'),
        _json = lib.lookupFunction<_JsonNative, _JsonDart>('ix_face_result_json'),
        _release = lib.lookupFunction<_ReleaseNative, _ReleaseDart>('ix_face_result_release'),
        _destroy = lib.lookupFunction<_DestroyNative, _DestroyDart>('ix_face_destroy'),
        _activate = lib.lookupFunction<_ActivateNative, _ActivateDart>('ix_face_activate');

  final int Function() abi;
  final _CreateDart _create;
  final _ExecuteDart _execute;
  final _JsonDart _json;
  final _ReleaseDart _release;
  final _DestroyDart _destroy;
  final _ActivateDart _activate;

  static _Native open() {
    for (final path in _candidates()) {
      if (!File(path).existsSync()) continue;
      final dir = File(path).parent.path;
      final runtime = Platform.isWindows
          ? '$dir/onnxruntime.dll'
          : Platform.isMacOS
              ? '$dir/libonnxruntime.1.dylib'
              : '$dir/libonnxruntime.so.1';
      if (File(runtime).existsSync()) {
        DynamicLibrary.open(runtime);
      }
      return _Native(DynamicLibrary.open(path));
    }
    throw StateError('The Identixia library was not found next to the app.');
  }

  Pointer<Void> create(String config) {
    final held = _pack(config, null);
    final ctx = calloc<Pointer<Void>>();
    final out = calloc<Pointer<Void>>();
    try {
      final status = _create(held.request, ctx, out);
      final detail = out.value == nullptr ? '' : _read(out.value);
      if (status != 0 || ctx.value == nullptr) {
        throw StateError('open failed (status $status)${detail.isEmpty ? '' : ': $detail'}');
      }
      return ctx.value;
    } finally {
      held.free();
      calloc.free(ctx);
      calloc.free(out);
    }
  }

  String execute(Pointer<Void> ctx, String request, Map<String, Uint8List> parts) {
    final held = _pack(request, parts);
    final out = calloc<Pointer<Void>>();
    try {
      _execute(ctx, held.request, out);
      if (out.value == nullptr) throw StateError('execute returned no result');
      return _read(out.value);
    } finally {
      held.free();
      calloc.free(out);
    }
  }

  int activate(String license) {
    final bytes = license.toNativeUtf8();
    try {
      return _activate(bytes);
    } finally {
      malloc.free(bytes);
    }
  }

  void destroy(Pointer<Void> ctx) => _destroy(ctx);

  String _read(Pointer<Void> result) {
    final blob = _json(result);
    final text = blob.ptr == nullptr ? '{}' : blob.ptr.cast<Utf8>().toDartString(length: blob.len);
    _release(result);
    return text;
  }
}

class _Held {
  _Held(this.request, this.owned);
  final Pointer<IxRequest> request;
  final List<Pointer<NativeType>> owned;
  void free() {
    for (final pointer in owned) {
      calloc.free(pointer);
    }
  }
}

_Held _pack(String json, Map<String, Uint8List>? parts) {
  final owned = <Pointer<NativeType>>[];
  Pointer<Uint8> copy(List<int> bytes) {
    final pointer = calloc<Uint8>(bytes.isEmpty ? 1 : bytes.length);
    if (bytes.isNotEmpty) pointer.asTypedList(bytes.length).setAll(0, bytes);
    owned.add(pointer);
    return pointer;
  }

  final jsonBytes = utf8.encode(json);
  final request = calloc<IxRequest>();
  owned.add(request);
  request.ref.structSize = sizeOf<IxRequest>();
  request.ref.json.ptr = copy(jsonBytes);
  request.ref.json.len = jsonBytes.length;
  request.ref.parts = nullptr;
  request.ref.partCount = 0;
  if (parts != null && parts.isNotEmpty) {
    final array = calloc<IxPart>(parts.length);
    owned.add(array);
    var index = 0;
    for (final entry in parts.entries) {
      final name = utf8.encode(entry.key);
      array[index].name.ptr = copy(name);
      array[index].name.len = name.length;
      array[index].data.ptr = copy(entry.value);
      array[index].data.len = entry.value.length;
      index++;
    }
    request.ref.parts = array;
    request.ref.partCount = parts.length;
  }
  return _Held(request, owned);
}

List<String> _candidates() {
  final exe = File(Platform.resolvedExecutable).parent.path;
  final roots = <String>[
    exe,
    '$exe/lib',
    '$exe/../Frameworks',
    '$exe/../Resources',
    if (Platform.environment['IDENTIXIA_LIB'] != null) Platform.environment['IDENTIXIA_LIB']!,
  ];
  final names = Platform.isWindows
      ? ['identixia_face.dll']
      : Platform.isMacOS
          ? ['libidentixia_face.dylib']
          : ['libidentixia_face.so'];
  return [for (final root in roots) for (final name in names) '$root/$name'];
}
