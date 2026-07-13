# flutter_harfbuzz

[HarfBuzz](https://harfbuzz.github.io/) text shaping for Flutter via `dart:ffi`.

HarfBuzz turns a Unicode string into a sequence of positioned glyphs, correctly
handling complex scripts — Arabic/Persian joining and ligatures, Indic
reordering, kerning, OpenType features, and bidirectional runs. This package
compiles HarfBuzz **from source** as part of your app's native build and exposes
a small, friendly Dart API on top of it.

| Platform | Supported | How the native library ships |
| --- | :---: | --- |
| Android | ✅ | `libflutter_harfbuzz.so` (NDK/CMake) |
| iOS | ✅ | linked via CocoaPods |
| macOS | ✅ | linked via CocoaPods |
| Windows | ✅ | `flutter_harfbuzz.dll` (MSVC/CMake) |
| Linux | ✅ | `libflutter_harfbuzz.so` (CMake) |
| Web | ❌ | not supported (`dart:ffi` is unavailable) |

Vendored HarfBuzz version: **14.2.1**.

## Why use it

Flutter already shapes text for its own widgets, but it does not give you access
to the raw shaping result — the glyph IDs, clusters, and per-glyph advances and
offsets. If you are building a custom text renderer, a PDF/canvas exporter, a
typography tool, or anything that needs to position glyphs itself (especially for
Persian/Arabic), you need a shaping engine you can call directly. That is what
HarfBuzz is, and what this package gives you.

## Install

Add the dependency:

```sh
flutter pub add flutter_harfbuzz
```

or add it to your `pubspec.yaml`:

```yaml
dependencies:
  flutter_harfbuzz: ^0.1.0
```

There is **nothing else to configure** — HarfBuzz is compiled from source and
bundled automatically by the Flutter build for every supported platform. No ICU,
FreeType, or GLib is required.

### Platform requirements

| Platform | Minimum |
| --- | --- |
| Android | `minSdk` 24, NDK (installed automatically by Flutter) |
| iOS | 12.0 |
| macOS | 10.14 |
| Windows | Desktop toolchain (Visual Studio with C++) |
| Linux | `cmake`, a C++17 compiler |

The first build on each desktop/iOS platform compiles the whole HarfBuzz
library, so it can take a little longer than usual; subsequent builds are cached.

## Quick start

```dart
import 'package:flutter_harfbuzz/flutter_harfbuzz.dart';

Future<void> shapeSomething() async {
  // 1. Load a font — no manual asset loading required.
  final font = await HarfBuzzFont.loadDefault(); // bundled Noto Sans

  // Or use any family from your pubspec.yaml:
  // final font = await HarfBuzzFont.loadFamily('Vazirmatn');

  // 2. Shape a run of text.
  final result = font.shape(
    'سلام دنیا',
    direction: Direction.rtl,
    script: 'Arab',
    language: 'fa',
  );

  // 3. Read the positioned glyphs.
  for (final glyph in result.glyphs) {
    print('glyph ${glyph.glyphId}  cluster ${glyph.cluster}  '
        'advance ${glyph.xAdvance}');
  }

  font.dispose();
}
```

## Guide

### Loading a font

You do **not** have to load raw font bytes yourself. Pick whichever fits your
app:

```dart
// Bundled with the plugin — works out of the box (Noto Sans, good for Latin).
final font = await HarfBuzzFont.loadDefault();

// Any font family registered in your pubspec.yaml (same name as TextStyle):
final font = await HarfBuzzFont.loadFamily('Vazirmatn');
final bold = await HarfBuzzFont.loadFamily(
  'Roboto',
  weight: FontWeight.w700,
  style: FontStyle.italic,
);

// Match a Flutter TextStyle — uses fontFamily, weight and style.
// Pass [BuildContext] to inherit DefaultTextStyle / Theme font when family is null.
final font = await HarfBuzzFont.fromTextStyle(
  Theme.of(context).textTheme.bodyLarge!,
  context: context,
);

// Low-level: from bytes or a filesystem path (e.g. downloaded fonts).
final font = HarfBuzzFont.fromBytes(bytes);
final font = HarfBuzzFont.fromFile('/path/to/font.ttf');
```

> **Complex scripts:** the bundled default covers Latin well. For Persian/Arabic,
> register an appropriate font in your `pubspec.yaml` and load it with
> [loadFamily] or [fromTextStyle] — the same fonts Flutter already uses for
> widgets.

```dart
// For a font collection (.ttc), pick a face:
final font = HarfBuzzFont.fromBytes(bytes, faceIndex: 1);
```

### Shaping text

`shape()` is the core call. Everything except the text is optional:

```dart
final result = font.shape(
  text,
  direction: Direction.rtl,          // Direction.ltr / rtl / ttb / btt
  script: 'Arab',                    // ISO 15924
  language: 'fa',                    // BCP 47
  features: ['liga', '-kern', 'ss01=1'], // HarfBuzz feature strings
);
```

If `direction`, `script`, or `language` are omitted, HarfBuzz guesses them from
the Unicode properties of the text.

> **`shape()` handles one direction at a time.** For a single-script string
> that is fine, but for text that mixes directions (e.g. Latin + Persian, or a
> price like `قیمت: 100 دلار`) use [`shapeBidi()`](#mixed--bidirectional-text)
> instead, otherwise one of the scripts comes out reversed.

### Mixed / bidirectional text

HarfBuzz shapes a single run with a single direction — it does **not** implement
the Unicode Bidirectional Algorithm. So shaping `'hello سلام دنیا'` as one run
reverses either the Latin or the Persian part.

`shapeBidi()` fixes this: it itemizes the text into directional runs (applying
the bidi algorithm), shapes each run with its own direction, and returns the
glyphs already in **visual, left-to-right order** — so you can just advance the
pen from left to right:

```dart
final result = font.shapeBidi(
  'hello سلام دنیا',
  base: Direction.rtl, // base/paragraph direction; omit to auto-detect
  style: const TextStyle(fontSize: 48),
);

var x = 0.0;
for (final glyph in result.glyphs) {
  final path = font.getGlyphPath(glyph.glyphId);
  canvas.save();
  canvas.translate(x + glyph.xOffset, glyph.yOffset);
  canvas.drawPath(path, paint);
  canvas.restore();
  x += glyph.xAdvance;
}
```

`shapeBidi()` takes the same `language`, `features`, and `style` parameters as
`shape()`; they are applied to every run.

You can also pass a Flutter [`TextStyle`] and let the package translate the
relevant fields for you — `fontSize`, `fontWeight`, `letterSpacing`,
`fontFeatures`, and `height`:

```dart
final result = font.shape(
  'Hello',
  style: const TextStyle(
    fontSize: 48,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.5,
    fontFeatures: [FontFeature.enable('smcp')],
  ),
);
```

When `fontSize` is provided, the output advances/offsets are scaled to pixels for
you (see [Units and scaling](#units-and-scaling)).

### The result

`shape()` returns a [`ShapeResult`]:

| Member | Description |
| --- | --- |
| `glyphs` | `List<ShapedGlyph>` in visual (left-to-right for `ltr`, laid out) order |
| `direction` | The resolved `Direction` the run was shaped with |
| `lineHeight` | Suggested line height (ascender − descender + line gap) |
| `length` | Number of glyphs |
| `totalXAdvance` / `totalYAdvance` | Sum of advances (run width / height) |

Each [`ShapedGlyph`] has `glyphId`, `cluster`, `xAdvance`, `yAdvance`,
`xOffset`, and `yOffset`.

### Drawing glyphs

`getGlyphPath` returns a glyph outline as a `dart:ui` `Path`, already flipped to
Flutter's Y-down coordinate system, so you can paint shaped text yourself with a
`CustomPainter`:

```dart
final result = font.shape('Hello', style: const TextStyle(fontSize: 64));
var x = 0.0;
for (final glyph in result.glyphs) {
  final path = font.getGlyphPath(glyph.glyphId);
  canvas.save();
  canvas.translate(x + glyph.xOffset, glyph.yOffset);
  canvas.drawPath(path, Paint()..color = Colors.black);
  canvas.restore();
  x += glyph.xAdvance;
}
```

### Units and scaling

By default a font's scale equals its units-per-em, so advances and offsets come
out in **font design units**. To get pixel values:

* pass a `TextStyle(fontSize: ...)` to `shape()` (easiest), or
* call `font.setScale(size, size)` yourself, or
* call `font.setScale(size * 64, size * 64)` for sub-pixel precision.

`font.unitsPerEm` gives the font's design grid (e.g. 1000 or 2048).

### Clusters

`ShapedGlyph.cluster` maps a glyph back to the input text. For text added as
UTF-8, it is the **byte offset** of the cluster the glyph belongs to. Several
glyphs can share a cluster (ligatures) and one input character can map to several
glyphs (decomposition).

### Memory management

`HarfBuzzFont` owns native resources. Always call `dispose()` when finished
(e.g. in your `State.dispose`). Using a font after `dispose()` throws a
`StateError`. `shape()` and `getGlyphPath()` clean up all of their own temporary
native allocations.

## API reference

| Member | Description |
| --- | --- |
| `HarfBuzz.version` | HarfBuzz version string the library was built against. |
| `HarfBuzzFont.loadDefault()` | Bundled Noto Sans — no pubspec fonts needed. |
| `HarfBuzzFont.loadFamily(name, {weight, style})` | Load from app [FontManifest.json] by family name. |
| `HarfBuzzFont.fromTextStyle(style, {context})` | Resolve font from a [TextStyle] / theme. |
| `HarfBuzzFont.fromBytes(Uint8List, {faceIndex})` | Load a font from memory (bytes are copied). |
| `HarfBuzzFont.fromFile(String path, {faceIndex})` | Load a font from disk (memory-mapped). |
| `font.unitsPerEm` | The font's units-per-em. |
| `font.setScale(x, y)` / `font.setPpem(x, y)` | Output scaling / pixels-per-em. |
| `font.shape(text, {direction, script, language, features, style})` | Shape a single-direction run → `ShapeResult`. |
| `font.shapeBidi(text, {base, language, features, style})` | Shape mixed LTR/RTL text (bidi) → `ShapeResult` in visual order. |
| `font.getGlyphPath(glyphId)` | Glyph outline as a `ui.Path`. |
| `font.dispose()` | Free the native font/face. |
| `Direction` | `ltr`, `rtl`, `ttb`, `btt` (+ `isHorizontal` / `isVertical`). |
| `ShapeResult` | `glyphs`, `direction`, `lineHeight`, `length`, `totalXAdvance`, `totalYAdvance`. |
| `ShapedGlyph` | `glyphId`, `cluster`, `xAdvance`, `yAdvance`, `xOffset`, `yOffset`. |

`features` accepts HarfBuzz feature strings such as `'liga'`, `'-kern'`, or
`'aalt=2'`.

## How it works

* The HarfBuzz C++ source is vendored under `src/harfbuzz/` and compiled into the
  plugin's native library by each platform's build via the shared
  `src/CMakeLists.txt` (Android/Windows/Linux) or a CocoaPods forwarder
  (iOS/macOS). Only HarfBuzz's single-file "amalgamation" (`harfbuzz.cc`) is
  compiled, so the whole engine builds as one translation unit.
* HarfBuzz ships a **built-in Unicode database**, so there is **no ICU,
  FreeType, or GLib dependency** — shaping works standalone on every platform.
* The `hb_*` functions are bound directly from Dart. The bindings in
  `lib/src/harfbuzz_bindings.dart` are hand-written and cover the core shaping
  API. (To regenerate the *full* HarfBuzz API with `package:ffigen`, install
  LLVM and run `dart run ffigen` — see `ffigen.yaml`.)

## Example app

The [`example/`](example/) app runs on Android, iOS, macOS, Windows, and Linux.
It shapes Persian, Arabic, and Latin runs and shows the HarfBuzz version, glyph
counts, and a per-glyph table. A second screen ("Shadow Text Demo") renders
shaped glyph outlines with `getGlyphPath` and live controls for font, size,
weight, spacing, and blur.

```sh
cd example
flutter run           # add -d windows / -d macos / -d chrome-less device as needed
```

## Licenses

This package's own code is under the license in `LICENSE`. The bundled HarfBuzz
source is under HarfBuzz's "Old MIT" license — see `src/harfbuzz/COPYING`. The
example bundles the Vazirmatn font under the SIL Open Font License
(`example/assets/fonts/OFL.txt`).
