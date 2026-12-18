import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

/// 本机凭据保护。
///
/// Windows 上用 DPAPI（当前用户作用域）加密后存 `dpapi:<base64>`，
/// 其他平台与加密失败时退回明文，读取时靠前缀区分，旧明文配置照常可用。
/// 只保护「落盘的副本」，内存与界面里的密码仍是明文。
const String _kDpapiPrefix = 'dpapi:';

String encryptSecret(String plain) {
  if (plain.isEmpty || !Platform.isWindows) return plain;
  try {
    final encrypted = _bindings().protect(utf8.encode(plain));
    if (encrypted == null) return plain;
    return '$_kDpapiPrefix${base64Encode(encrypted)}';
  } catch (_) {
    return plain;
  }
}

String decryptSecret(String stored) {
  if (stored.isEmpty) return '';
  if (!stored.startsWith(_kDpapiPrefix)) return stored;
  if (!Platform.isWindows) return '';
  try {
    final bytes = _bindings().unprotect(
      base64Decode(stored.substring(_kDpapiPrefix.length)),
    );
    if (bytes == null) return '';
    return utf8.decode(bytes);
  } catch (_) {
    return '';
  }
}

_Dpapi _bindings() => _cached ??= _Dpapi();

_Dpapi? _cached;

final class _DataBlob extends Struct {
  @Uint32()
  external int cbData;
  external Pointer<Uint8> pbData;
}

typedef _CryptProtectDataC = Int32 Function(
  Pointer<_DataBlob> pDataIn,
  Pointer<Uint16> szDataDescr,
  Pointer<_DataBlob> pOptionalEntropy,
  Pointer<Void> pvReserved,
  Pointer<Void> pPromptStruct,
  Uint32 dwFlags,
  Pointer<_DataBlob> pDataOut,
);
typedef _CryptProtectDataDart = int Function(
  Pointer<_DataBlob> pDataIn,
  Pointer<Uint16> szDataDescr,
  Pointer<_DataBlob> pOptionalEntropy,
  Pointer<Void> pvReserved,
  Pointer<Void> pPromptStruct,
  int dwFlags,
  Pointer<_DataBlob> pDataOut,
);

typedef _CryptUnprotectDataC = Int32 Function(
  Pointer<_DataBlob> pDataIn,
  Pointer<Pointer<Uint16>> ppszDataDescr,
  Pointer<_DataBlob> pOptionalEntropy,
  Pointer<Void> pvReserved,
  Pointer<Void> pPromptStruct,
  Uint32 dwFlags,
  Pointer<_DataBlob> pDataOut,
);
typedef _CryptUnprotectDataDart = int Function(
  Pointer<_DataBlob> pDataIn,
  Pointer<Pointer<Uint16>> ppszDataDescr,
  Pointer<_DataBlob> pOptionalEntropy,
  Pointer<Void> pvReserved,
  Pointer<Void> pPromptStruct,
  int dwFlags,
  Pointer<_DataBlob> pDataOut,
);

typedef _LocalAllocC = Pointer<Void> Function(Uint32 uFlags, IntPtr uBytes);
typedef _LocalAllocDart = Pointer<Void> Function(int uFlags, int uBytes);
typedef _LocalFreeC = Pointer<Void> Function(Pointer<Void> hMem);
typedef _LocalFreeDart = Pointer<Void> Function(Pointer<Void> hMem);

/// DPAPI 绑定的最小封装：只做 DATA_BLOB 的进出，不引入 package:ffi。
class _Dpapi {
  _Dpapi() {
    final crypt32 = DynamicLibrary.open('crypt32.dll');
    final kernel32 = DynamicLibrary.open('kernel32.dll');
    _cryptProtect =
        crypt32.lookupFunction<_CryptProtectDataC, _CryptProtectDataDart>(
            'CryptProtectData');
    _cryptUnprotect =
        crypt32.lookupFunction<_CryptUnprotectDataC, _CryptUnprotectDataDart>(
            'CryptUnprotectData');
    _localAlloc =
        kernel32.lookupFunction<_LocalAllocC, _LocalAllocDart>('LocalAlloc');
    _localFree =
        kernel32.lookupFunction<_LocalFreeC, _LocalFreeDart>('LocalFree');
  }

  late final _CryptProtectDataDart _cryptProtect;
  late final _CryptUnprotectDataDart _cryptUnprotect;
  late final _LocalAllocDart _localAlloc;
  late final _LocalFreeDart _localFree;

  /// LPTR = LMEM_FIXED | LMEM_ZEROINIT：分配即清零，避免残留密钥材料。
  static const int _lptr = 0x0040;

  /// CRYPTPROTECT_UI_FORBIDDEN：不弹任何系统对话框。
  static const int _uiForbidden = 0x1;

  Uint8List? protect(List<int> input) {
    final scratch = <Pointer<Void>>[];
    Pointer<Void> alloc(int size) {
      final pointer = _localAlloc(_lptr, size);
      if (pointer == nullptr) throw StateError('LocalAlloc 失败');
      scratch.add(pointer);
      return pointer;
    }

    try {
      final blobIn = alloc(sizeOf<_DataBlob>()).cast<_DataBlob>();
      final bufferIn = alloc(input.length).cast<Uint8>();
      bufferIn.asTypedList(input.length).setAll(0, input);
      blobIn.ref
        ..cbData = input.length
        ..pbData = bufferIn;
      final blobOut = alloc(sizeOf<_DataBlob>()).cast<_DataBlob>();
      final ok = _cryptProtect(
        blobIn,
        nullptr,
        nullptr,
        nullptr,
        nullptr,
        _uiForbidden,
        blobOut,
      );
      if (ok == 0) return null;
      final result = Uint8List.fromList(
          blobOut.ref.pbData.asTypedList(blobOut.ref.cbData));
      _localFree(blobOut.ref.pbData.cast<Void>());
      return result;
    } finally {
      for (final pointer in scratch) {
        _localFree(pointer);
      }
    }
  }

  Uint8List? unprotect(List<int> input) {
    final scratch = <Pointer<Void>>[];
    Pointer<Void> alloc(int size) {
      final pointer = _localAlloc(_lptr, size);
      if (pointer == nullptr) throw StateError('LocalAlloc 失败');
      scratch.add(pointer);
      return pointer;
    }

    try {
      final blobIn = alloc(sizeOf<_DataBlob>()).cast<_DataBlob>();
      final bufferIn = alloc(input.length).cast<Uint8>();
      bufferIn.asTypedList(input.length).setAll(0, input);
      blobIn.ref
        ..cbData = input.length
        ..pbData = bufferIn;
      final blobOut = alloc(sizeOf<_DataBlob>()).cast<_DataBlob>();
      final ok = _cryptUnprotect(
        blobIn,
        nullptr,
        nullptr,
        nullptr,
        nullptr,
        _uiForbidden,
        blobOut,
      );
      if (ok == 0) return null;
      final result = Uint8List.fromList(
          blobOut.ref.pbData.asTypedList(blobOut.ref.cbData));
      _localFree(blobOut.ref.pbData.cast<Void>());
      return result;
    } finally {
      for (final pointer in scratch) {
        _localFree(pointer);
      }
    }
  }
}
