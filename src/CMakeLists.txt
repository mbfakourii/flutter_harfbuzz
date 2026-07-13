# The Flutter tooling requires that developers have CMake 3.10 or later
# installed. You should not increase this version, as doing so will cause
# the plugin to fail to compile for some customers of the plugin.
cmake_minimum_required(VERSION 3.10)

# HarfBuzz is C++, so the project must enable the CXX language as well.
project(flutter_harfbuzz_library VERSION 0.0.1 LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Build HarfBuzz from its single-translation-unit "amalgamation" (harfbuzz.cc)
# together with a thin C wrapper. The amalgamation #includes every core .cc
# file, so only one object is compiled. HarfBuzz ships a built-in Unicode
# database (hb-ucd), which means it shapes text completely standalone with no
# ICU / FreeType / GLib dependency. The platform-specific and optional-integration
# sources pulled in by harfbuzz.cc (CoreText, DirectWrite, GDI, Uniscribe,
# FreeType, GLib, Graphite2, WASM) are all guarded by HAVE_* feature macros that
# are never defined here, so on Android they compile to nothing.
add_library(flutter_harfbuzz SHARED
  "flutter_harfbuzz.c"
  "harfbuzz/src/harfbuzz.cc"
)

target_include_directories(flutter_harfbuzz PRIVATE
  "${CMAKE_CURRENT_SOURCE_DIR}/harfbuzz/src"
)

# The unity build emits a lot of internal warnings; silence them so the plugin
# build log stays readable. This does not affect correctness.
if (MSVC)
  target_compile_options(flutter_harfbuzz PRIVATE /w)
else()
  target_compile_options(flutter_harfbuzz PRIVATE -w)
endif()

set_target_properties(flutter_harfbuzz PROPERTIES
  PUBLIC_HEADER flutter_harfbuzz.h
  OUTPUT_NAME "flutter_harfbuzz"
)

target_compile_definitions(flutter_harfbuzz PUBLIC DART_SHARED_LIB)

if (ANDROID)
  # Support Android 15 16k page size
  target_link_options(flutter_harfbuzz PRIVATE "-Wl,-z,max-page-size=16384")
endif()

if (WIN32)
  # By default MSVC does not export any symbols from a DLL, which would make the
  # hb_* functions invisible to dart:ffi. HarfBuzz adds `__declspec(dllexport)`
  # to its public API when HB_DLL_EXPORT is defined, so turn that on here.
  target_compile_definitions(flutter_harfbuzz PRIVATE HB_DLL_EXPORT)
endif()
