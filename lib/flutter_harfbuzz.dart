/// HarfBuzz text shaping for Flutter.
///
/// HarfBuzz is compiled from source into the plugin's native library and
/// accessed through `dart:ffi`. It shapes complex scripts (Arabic/Persian,
/// Indic, etc.) — turning a Unicode string into positioned glyphs — without
/// any ICU/FreeType dependency.
///
/// Supported platforms: Android, iOS, macOS, Windows and Linux.
///
/// Get started with [HarfBuzzFont.load], [HarfBuzzFont.loadDefault],
/// [HarfBuzzFont.loadFamily], [HarfBuzzFont.fromTextStyle],
/// [HarfBuzzFont.fromBytes], or [HarfBuzzFont.fromFile]. Call [HarfBuzzFont.shape], and read the resulting
/// [ShapeResult] / [ShapedGlyph].
library;

export 'src/harfbuzz_font.dart' show HarfBuzz, HarfBuzzFont;
export 'src/models.dart' show Direction, ShapedGlyph, ShapeResult;
