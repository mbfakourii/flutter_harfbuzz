# The Flutter tooling requires that developers have a version of Visual Studio
# installed that includes CMake 3.14 or later. You should not increase this
# version, as doing so will cause the plugin to fail to compile for some
# customers of the plugin.
cmake_minimum_required(VERSION 3.14)

# Project-level configuration.
set(PROJECT_NAME "flutter_harfbuzz")
project(${PROJECT_NAME} LANGUAGES C CXX)

# Build the shared HarfBuzz library from the platform-agnostic source shared by
# every platform (see ../src/CMakeLists.txt). This produces
# flutter_harfbuzz.dll, which dart:ffi opens at runtime.
add_subdirectory("${CMAKE_CURRENT_SOURCE_DIR}/../src" "${CMAKE_CURRENT_BINARY_DIR}/shared")

# List of absolute paths to libraries that should be bundled with the plugin.
# This list could contain prebuilt libraries, or libraries created by an
# external build triggered from this build file.
set(flutter_harfbuzz_bundled_libraries
  $<TARGET_FILE:flutter_harfbuzz>
  PARENT_SCOPE
)
