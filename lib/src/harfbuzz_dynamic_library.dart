import 'dart:ffi' as ffi;
import 'dart:io' show Platform;

import 'harfbuzz_bindings.dart';

const String _libName = 'flutter_harfbuzz';

/// Opens the native library that HarfBuzz is compiled into.
///
/// The native build is shared across every platform (see `src/CMakeLists.txt`
/// and the per-platform build files), so the only thing that differs here is
/// how the resulting library is located at runtime:
///
/// * Android / Linux: a `lib<name>.so` shared object.
/// * Windows: a `<name>.dll`.
/// * iOS / macOS: the plugin may be linked either as a dynamic framework or
///   statically into the host app, so we try the framework first and fall back
///   to the running process (static linking).
ffi.DynamicLibrary _openLibrary() {
  if (Platform.isAndroid || Platform.isLinux || Platform.isFuchsia) {
    return ffi.DynamicLibrary.open('lib$_libName.so');
  }
  if (Platform.isWindows) {
    return ffi.DynamicLibrary.open('$_libName.dll');
  }
  if (Platform.isMacOS || Platform.isIOS) {
    try {
      return ffi.DynamicLibrary.open('$_libName.framework/$_libName');
    } catch (_) {
      // When the FFI plugin is statically linked, its symbols live in the host
      // process rather than a standalone framework.
      return ffi.DynamicLibrary.process();
    }
  }
  throw UnsupportedError(
      'flutter_harfbuzz: unsupported platform ${Platform.operatingSystem}');
}

/// Process-wide HarfBuzz bindings, lazily initialized on first use.
final HarfBuzzBindings hb = HarfBuzzBindings(_openLibrary());
