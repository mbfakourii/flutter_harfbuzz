## 0.1.0

* **Load fonts without raw bytes.** New helpers:
  * `HarfBuzzFont.loadDefault()` — bundled Noto Sans, works with zero font setup.
  * `HarfBuzzFont.loadFamily(name, {weight, style})` — resolves a family from
    the app's `FontManifest.json` (pubspec fonts).
  * `HarfBuzzFont.fromTextStyle(style, {context})` — uses `TextStyle.fontFamily`
    (or `DefaultTextStyle` when [context] is passed).
* **Added bidirectional text support via `HarfBuzzFont.shapeBidi()`.** It applies
  the Unicode Bidirectional Algorithm to itemize mixed LTR/RTL text (e.g.
  `hello سلام دنیا`) into directional runs, shapes each run with its own
  direction, and returns the glyphs in visual (left-to-right) order. This fixes
  one script coming out reversed when mixing e.g. Latin and Persian/Arabic. The
  example's "Shadow Text Demo" now uses it.
* **Added iOS, macOS, Windows, and Linux support.** HarfBuzz is now compiled
  from source on every desktop and mobile platform (Android, iOS, macOS,
  Windows, Linux) from the shared `src/` tree — CMake for Android/Windows/Linux
  and CocoaPods forwarders for iOS/macOS.
* Windows: export the `hb_*` symbols from the DLL (`HB_DLL_EXPORT`) so they are
  reachable via `dart:ffi`, and use MSVC-compatible warning flags.
* Made the native library loader robust on Apple platforms (falls back to the
  running process when the plugin is statically linked).
* Cleaned up the `Direction` enum: removed the meaningless `aa1`/`aa2`/`aa3`/
  `aa8` placeholder values and added `isHorizontal` / `isVertical` helpers.
  **Breaking:** those placeholder values no longer exist.
* Rounded (instead of truncated) fractional `TextStyle.fontSize` when scaling.
* Added unit tests and expanded documentation (README guide, dartdoc, example
  README).

## 0.0.1

* Initial release.
* HarfBuzz 14.2.1 compiled from source (amalgamation) for Android via NDK/CMake.
* Hand-written `dart:ffi` bindings for the core shaping API.
* High-level API: `HarfBuzzFont.fromBytes` / `fromFile`, `shape`, `dispose`,
  plus `ShapeResult` / `ShapedGlyph` / `Direction`.
* Example app demonstrating Persian/Arabic (RTL) and Latin shaping.
* Standalone shaping with HarfBuzz's built-in Unicode database — no ICU /
  FreeType / GLib dependency.
