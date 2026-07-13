#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint flutter_harfbuzz.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'flutter_harfbuzz'
  s.version          = '0.1.0'
  s.summary          = 'HarfBuzz text shaping for Flutter via dart:ffi.'
  s.description      = <<-DESC
Shapes complex scripts (Arabic/Persian, Indic, Latin, ...) using the HarfBuzz
engine compiled from source. This FFI plugin exposes glyph ids, clusters and
per-glyph advances/offsets to Dart.
                       DESC
  s.homepage         = 'https://github.com/mbfakourii/flutter_harfbuzz'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'flutter_harfbuzz' => 'flutter_harfbuzz@users.noreply.github.com' }

  # This will ensure the source files in Classes/ are included in the native
  # builds of apps using this FFI plugin. Podspecs do not support source files
  # outside the podspec directory, so Classes/ contains small forwarder files
  # that relatively `#include` the shared C/C++ sources under ../src so that the
  # exact same HarfBuzz build is used across every platform.
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'Flutter'
  s.platform = :ios, '12.0'

  # HarfBuzz is C++17. Silence its (harmless) internal warnings, and make sure
  # the public headers can be found by the forwarder that includes them.
  s.pod_target_xcconfig = {
    'DEFINES_MODULE' => 'YES',
    'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386',
    'CLANG_CXX_LANGUAGE_STANDARD' => 'c++17',
    'CLANG_CXX_LIBRARY' => 'libc++',
    'GCC_WARN_INHIBIT_ALL_WARNINGS' => 'YES',
    'HEADER_SEARCH_PATHS' => '"$(PODS_TARGET_SRCROOT)/../src/harfbuzz/src"',
  }
end
