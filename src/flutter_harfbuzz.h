#include <stdint.h>

#if _WIN32
#define FFI_PLUGIN_EXPORT __declspec(dllexport)
#else
#define FFI_PLUGIN_EXPORT
#endif

// Returns the HarfBuzz version string the plugin was compiled against
// (e.g. "14.2.1").
//
// This is a thin wrapper kept so the plugin library always exports at least
// one symbol of its own and so the Dart side has a trivial call to validate
// that the native library loaded and linked correctly. The real API surface is
// the hb_* functions that are compiled into this very same shared library and
// bound directly from Dart via dart:ffi.
FFI_PLUGIN_EXPORT const char *flutter_harfbuzz_version(void);
