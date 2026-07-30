import 'dart:convert' show utf8;
import 'dart:ffi' as ffi;
import 'dart:typed_data' show Uint8List;
import 'dart:ui' as ui;

import 'package:ffi/ffi.dart';
import 'package:flutter/painting.dart' show FontStyle, FontWeight, TextStyle;
import 'package:flutter/widgets.dart' show BuildContext, DefaultTextStyle;

import 'bidi.dart';
import 'flutter_font_resolver.dart';
import 'harfbuzz_bindings.dart';
import 'harfbuzz_dynamic_library.dart';
import 'models.dart';

/// Top-level entry point for package-wide info.
class HarfBuzz {
  HarfBuzz._();

  /// The HarfBuzz version the native library was built against, e.g. "14.2.1".
  static String get version => hb.versionString().cast<Utf8>().toDartString();
}

/// A loaded font ready to shape text with HarfBuzz.
///
/// Create one with [HarfBuzzFont.load], [HarfBuzzFont.fromBytes],
/// [HarfBuzzFont.fromFile], [HarfBuzzFont.loadDefault],
/// [HarfBuzzFont.loadFamily], or [HarfBuzzFont.fromTextStyle]. Call [shape] as many times as needed, then
/// [dispose] it to release native memory.
///
/// ```dart
/// final font = HarfBuzzFont.fromBytes(ttfBytes);
/// final result = font.shape('سلام دنیا',
///     direction: Direction.rtl, script: 'Arab', language: 'fa');
/// for (final g in result.glyphs) {
///   print('glyph ${g.glyphId} advance ${g.xAdvance}');
/// }
/// font.dispose();
/// ```
class HarfBuzzFont {
  HarfBuzzFont._(this._face, this._font);

  final ffi.Pointer<hb_face_t> _face;
  final ffi.Pointer<hb_font_t> _font;
  bool _disposed = false;

  /// Target path written by the reused draw-func callbacks in [getGlyphPath].
  ui.Path? _drawTarget;

  ffi.Pointer<hb_draw_funcs_t>? _drawFuncs;
  ffi.NativeCallable<hb_draw_move_to_func_t>? _moveCallable;
  ffi.NativeCallable<hb_draw_line_to_func_t>? _lineCallable;
  ffi.NativeCallable<hb_draw_quadratic_to_func_t>? _quadCallable;
  ffi.NativeCallable<hb_draw_cubic_to_func_t>? _cubicCallable;
  ffi.NativeCallable<hb_draw_close_path_func_t>? _closeCallable;

  /// Glyph outlines keyed by glyph id at the current scale. Cleared whenever
  /// [setScale] changes the output scale.
  final Map<int, ui.Path> _pathCache = {};
  int? _pathCacheScaleX;
  int? _pathCacheScaleY;

  /// Loads a font from in-memory bytes (e.g. a TTF/OTF read from an asset).
  ///
  /// [faceIndex] selects a face inside a font collection (`.ttc`); use 0 for a
  /// normal single-face font. The bytes are copied into HarfBuzz, so the caller
  /// may reuse or discard [bytes] immediately after this returns.
  factory HarfBuzzFont.fromBytes(Uint8List bytes, {int faceIndex = 0}) {
    if (bytes.isEmpty) {
      throw ArgumentError.value(bytes, 'bytes', 'font data must not be empty');
    }
    final dataPtr = malloc<ffi.Uint8>(bytes.length);
    dataPtr.asTypedList(bytes.length).setAll(0, bytes);
    try {
      // HB_MEMORY_MODE_DUPLICATE makes HarfBuzz take its own copy.
      final blob = hb.blobCreate(
        dataPtr.cast<ffi.Char>(),
        bytes.length,
        hbMemoryModeDuplicate,
        ffi.nullptr,
        ffi.nullptr,
      );
      return _fromBlobAndDestroy(blob, faceIndex);
    } finally {
      malloc.free(dataPtr);
    }
  }

  /// Loads a font from a file path on disk. HarfBuzz memory-maps the file.
  factory HarfBuzzFont.fromFile(String path, {int faceIndex = 0}) {
    final pathPtr = path.toNativeUtf8();
    try {
      final blob = hb.blobCreateFromFile(pathPtr.cast<ffi.Char>());
      if (blob == ffi.nullptr) {
        throw StateError('flutter_harfbuzz: could not read font file: $path');
      }
      return _fromBlobAndDestroy(blob, faceIndex);
    } finally {
      malloc.free(pathPtr);
    }
  }

  /// Loads a font without requiring manual asset setup.
  ///
  /// Resolution order:
  /// 1. [family] when provided
  /// 2. [style.fontFamily] when [style] is set
  /// 3. [DefaultTextStyle] from [context]
  /// 4. Flutter's default font from [FontManifest.json] (e.g. Roboto)
  /// 5. The plugin's bundled Noto Sans
  ///
  /// ```dart
  /// // Zero-config — uses Theme / Roboto / bundled default:
  /// final font = await HarfBuzzFont.load(context: context);
  ///
  /// // Or pass a TextStyle (family optional):
  /// final font = await HarfBuzzFont.load(
  ///   style: Theme.of(context).textTheme.bodyLarge,
  ///   context: context,
  /// );
  /// ```
  static Future<HarfBuzzFont> load({
    BuildContext? context,
    TextStyle? style,
    String? family,
    FontWeight? weight,
    FontStyle? fontStyle,
    int faceIndex = 0,
  }) async {
    if (style != null) {
      return fromTextStyle(style, context: context, faceIndex: faceIndex);
    }

    var resolvedFamily = family;
    if ((resolvedFamily == null || resolvedFamily.isEmpty) &&
        context != null) {
      resolvedFamily = DefaultTextStyle.of(context).style.fontFamily;
    }

    if (resolvedFamily != null &&
        resolvedFamily.isNotEmpty &&
        !FlutterFontResolver.isIconFontFamily(resolvedFamily)) {
      return loadFamily(
        resolvedFamily,
        weight: weight,
        style: fontStyle,
        faceIndex: faceIndex,
      );
    }

    final bytes = await FlutterFontResolver.loadFlutterDefaultBytes(
      weight: weight,
      style: fontStyle,
    );
    return HarfBuzzFont.fromBytes(bytes, faceIndex: faceIndex);
  }

  /// Loads a usable default font for shaping.
  ///
  /// Prefers the plugin's bundled Noto Sans when that asset is present;
  /// otherwise falls back to the first non-icon family in the app's
  /// [FontManifest.json] (typically Roboto when `uses-material-design: true`).
  static Future<HarfBuzzFont> loadDefault({int faceIndex = 0}) async {
    try {
      final bytes = await FlutterFontResolver.loadBundledDefaultBytes();
      return HarfBuzzFont.fromBytes(bytes, faceIndex: faceIndex);
    } on Object {
      final bytes = await FlutterFontResolver.loadFlutterDefaultBytes();
      return HarfBuzzFont.fromBytes(bytes, faceIndex: faceIndex);
    }
  }

  /// Loads a font family registered in the app's [FontManifest.json].
  ///
  /// Any font declared under `flutter: fonts:` in your pubspec (or pulled in
  /// from a dependency) can be loaded by family name — the same names you pass
  /// to [TextStyle.fontFamily].
  ///
  /// ```dart
  /// final font = await HarfBuzzFont.loadFamily('Roboto');
  /// final bold = await HarfBuzzFont.loadFamily(
  ///   'Roboto',
  ///   weight: FontWeight.w700,
  /// );
  /// ```
  static Future<HarfBuzzFont> loadFamily(
    String family, {
    FontWeight? weight,
    FontStyle? style,
    int faceIndex = 0,
  }) async {
    final bytes = await FlutterFontResolver.loadFamilyBytes(
      family,
      weight: weight,
      style: style,
    );
    return HarfBuzzFont.fromBytes(bytes, faceIndex: faceIndex);
  }

  /// Loads the font described by [style].
  ///
  /// If [style.fontFamily] is set, the matching asset from
  /// [FontManifest.json] is loaded (respecting [TextStyle.fontWeight] and
  /// [TextStyle.fontStyle]). If it is omitted, [context] may be passed so the
  /// family from [DefaultTextStyle] is used. When neither is available, Flutter's
  /// default font from the manifest is loaded (e.g. Roboto), then the bundled
  /// default font ([loadDefault]).
  ///
  /// ```dart
  /// // Uses Theme/DefaultTextStyle font when family is null:
  /// final font = await HarfBuzzFont.fromTextStyle(
  ///   Theme.of(context).textTheme.bodyLarge!,
  ///   context: context,
  /// );
  ///
  /// // No fontFamily needed — resolves Roboto / bundled default automatically:
  /// final font = await HarfBuzzFont.fromTextStyle(const TextStyle(fontSize: 48));
  ///
  /// // Or pass an explicit family:
  /// final font = await HarfBuzzFont.fromTextStyle(
  ///   const TextStyle(fontFamily: 'Vazirmatn', fontSize: 48),
  /// );
  /// ```
  static Future<HarfBuzzFont> fromTextStyle(
    TextStyle style, {
    BuildContext? context,
    int faceIndex = 0,
  }) async {
    var effectiveStyle = style;
    if (context != null) {
      effectiveStyle = DefaultTextStyle.of(context).style.merge(style);
    }

    final family = effectiveStyle.fontFamily;
    if (family != null &&
        family.isNotEmpty &&
        !FlutterFontResolver.isIconFontFamily(family)) {
      return loadFamily(
        family,
        weight: effectiveStyle.fontWeight,
        style: effectiveStyle.fontStyle,
        faceIndex: faceIndex,
      );
    }

    final bytes = await FlutterFontResolver.loadFlutterDefaultBytes(
      weight: effectiveStyle.fontWeight,
      style: effectiveStyle.fontStyle,
    );
    return HarfBuzzFont.fromBytes(bytes, faceIndex: faceIndex);
  }

  /// Builds face + font from a blob, then releases the caller's blob reference
  /// (the face keeps its own reference). Throws if the blob is not a valid font.
  static HarfBuzzFont _fromBlobAndDestroy(
    ffi.Pointer<hb_blob_t> blob,
    int faceIndex,
  ) {
    final face = hb.faceCreate(blob, faceIndex);
    hb.blobDestroy(blob);
    if (hb.faceGetGlyphCount(face) == 0) {
      hb.faceDestroy(face);
      throw StateError('flutter_harfbuzz: data is not a valid font (0 glyphs)');
    }
    final font = hb.fontCreate(face);
    return HarfBuzzFont._(face, font);
  }

  /// The font's units-per-em (the coordinate grid the design uses, e.g. 1000
  /// or 2048).
  int get unitsPerEm => hb.faceGetUpem(_face);

  /// Sets the output scale. With the default scale (equal to [unitsPerEm]),
  /// shaped advances/offsets are in font design units. Set both to a pixel
  /// size to get pixel-ish values, or to `pixelSize * 64` for sub-pixel
  /// precision.
  void setScale(int xScale, int yScale) {
    _checkAlive();
    if (_pathCacheScaleX != xScale || _pathCacheScaleY != yScale) {
      _pathCache.clear();
      _pathCacheScaleX = xScale;
      _pathCacheScaleY = yScale;
    }
    hb.fontSetScale(_font, xScale, yScale);
  }

  /// Sets the pixels-per-em used for hinting-dependent shaping. Optional.
  void setPpem(int xPpem, int yPpem) {
    _checkAlive();
    hb.fontSetPpem(_font, xPpem, yPpem);
  }

  /// Shapes [text] and returns the resulting glyphs and positions.
  ///
  /// If [direction], [script] or [language] are omitted, HarfBuzz guesses them
  /// from the text (Unicode properties). [script] is an ISO 15924 tag such as
  /// `'Arab'` or `'Latn'`; [language] is a BCP 47 tag such as `'fa'` or
  /// `'en'`. [features] are HarfBuzz feature strings such as `'liga'`,
  /// `'-kern'`, or `'aalt=2'`.
  ///
  /// If [style] is provided, its `fontSize`, `fontWeight`, `letterSpacing`,
  /// `fontFeatures` and `height` are used.
  ShapeResult shape(
    String text, {
    Direction? direction,
    String? script,
    String? language,
    List<String>? features,
    TextStyle? style,
  }) {
    _checkAlive();

    final effectiveFontSize = style?.fontSize;
    final effectiveFontWeight = style?.fontWeight?.value.toDouble();
    final effectiveLetterSpacing = style?.letterSpacing;

    if (effectiveFontSize != null) {
      hb.fontSetPtem(_font, effectiveFontSize);
      // Also scale font design units to pixels if fontSize is set.
      // HarfBuzz default scale is upem. Round (rather than truncate) so
      // fractional sizes like 13.5 don't collapse to 13.
      final scale = effectiveFontSize.round();
      setScale(scale, scale);
    }

    if (effectiveFontWeight != null) {
      // 'wght' is the standard OpenType tag for font weight.
      hb.fontSetVariation(_font, 0x77676874, effectiveFontWeight);
    }

    final buffer = hb.bufferCreate();
    final bytes = utf8.encode(text);

    // Native scratch memory we must always free.
    final allocations = <ffi.Pointer<ffi.NativeType>>[];
    ffi.Pointer<hb_feature_t> featuresPtr = ffi.nullptr;

    final effectiveFeatures = <String>[];
    if (features != null) effectiveFeatures.addAll(features);
    if (style?.fontFeatures != null) {
      for (final feat in style!.fontFeatures!) {
        // Map FontFeature to HarfBuzz string, e.g. FontFeature('liga', 1) -> 'liga'
        if (feat.value == 1) {
          effectiveFeatures.add(feat.feature);
        } else if (feat.value == 0) {
          effectiveFeatures.add('-${feat.feature}');
        } else {
          effectiveFeatures.add('${feat.feature}=${feat.value}');
        }
      }
    }
    var featureCount = 0;

    try {
      if (bytes.isNotEmpty) {
        final textPtr = malloc<ffi.Uint8>(bytes.length);
        allocations.add(textPtr);
        textPtr.asTypedList(bytes.length).setAll(0, bytes);
        hb.bufferAddUtf8(
          buffer,
          textPtr.cast<ffi.Char>(),
          bytes.length,
          0,
          bytes.length,
        );
      }

      if (direction != null) {
        hb.bufferSetDirection(buffer, direction.value);
      }
      if (script != null) {
        final scriptPtr = script.toNativeUtf8();
        allocations.add(scriptPtr);
        hb.bufferSetScript(
          buffer,
          hb.scriptFromString(scriptPtr.cast<ffi.Char>(), -1),
        );
      }
      if (language != null) {
        final langPtr = language.toNativeUtf8();
        allocations.add(langPtr);
        hb.bufferSetLanguage(
          buffer,
          hb.languageFromString(langPtr.cast<ffi.Char>(), -1),
        );
      }

      // Fill in whatever the caller left unset.
      hb.bufferGuessSegmentProperties(buffer);

      if (effectiveFeatures.isNotEmpty) {
        featuresPtr = malloc<hb_feature_t>(effectiveFeatures.length);
        allocations.add(featuresPtr);
        for (final feature in effectiveFeatures) {
          final featPtr = feature.toNativeUtf8();
          allocations.add(featPtr);
          final ok = hb.featureFromString(
            featPtr.cast<ffi.Char>(),
            -1,
            featuresPtr + featureCount,
          );
          if (ok == 0) {
            throw ArgumentError.value(
              feature,
              'features',
              'not a valid HarfBuzz feature string',
            );
          }
          featureCount++;
        }
      }

      hb.shape(_font, buffer, featuresPtr, featureCount);

      var lineHeight = 0.0;
      var ascender = 0.0;
      var descender = 0.0;
      final extentsPtr = malloc<hb_font_extents_t>();
      try {
        final ok = hb.fontGetHExtents(_font, extentsPtr);
        if (ok != 0) {
          final extents = extentsPtr.ref;
          ascender = extents.ascender.toDouble();
          descender = extents.descender.toDouble();
          lineHeight = (extents.ascender - extents.descender + extents.line_gap)
              .toDouble();
          if (style?.height != null) {
            lineHeight *= style!.height!;
          }
        }
      } finally {
        malloc.free(extentsPtr);
      }

      final count = hb.bufferGetLength(buffer);
      final infos = hb.bufferGetGlyphInfos(buffer, ffi.nullptr);
      final positions = hb.bufferGetGlyphPositions(buffer, ffi.nullptr);

      final glyphs = <ShapedGlyph>[];
      for (var i = 0; i < count; i++) {
        final info = (infos + i).ref;
        final pos = (positions + i).ref;
        var xAdvance = pos.x_advance.toDouble();
        if (effectiveLetterSpacing != null) {
          xAdvance += effectiveLetterSpacing;
        }
        glyphs.add(
          ShapedGlyph(
            glyphId: info.codepoint,
            cluster: info.cluster,
            xAdvance: xAdvance,
            yAdvance: pos.y_advance.toDouble(),
            xOffset: pos.x_offset.toDouble(),
            yOffset: pos.y_offset.toDouble(),
          ),
        );
      }

      return ShapeResult(
        glyphs: glyphs,
        direction: Direction.fromValue(hb.bufferGetDirection(buffer)),
        lineHeight: lineHeight,
        ascender: ascender,
        descender: descender,
      );
    } finally {
      hb.bufferDestroy(buffer);
      for (final ptr in allocations) {
        malloc.free(ptr);
      }
    }
  }

  /// Shapes mixed left-to-right / right-to-left text correctly.
  ///
  /// Unlike [shape], which shapes the whole string as a single run with one
  /// [Direction], this applies the Unicode Bidirectional Algorithm to split the
  /// text into directional runs, shapes each run with its own direction, and
  /// returns the glyphs already in **visual** (left-to-right) order — ready to
  /// lay out by advancing the pen from left to right.
  ///
  /// Use this for any text that can contain both directions, e.g.
  /// `'hello سلام دنیا'` or `'قیمت: 100 دلار'`. For a single-script string
  /// [shape] is enough.
  ///
  /// [base] forces the paragraph (base) direction; pass `null` to detect it
  /// from the first strong character in the text. Only [Direction.ltr] and
  /// [Direction.rtl] are meaningful here. [language], [features] and [style]
  /// are applied to every run, exactly as in [shape].
  ///
  /// ```dart
  /// final result = font.shapeBidi('hello سلام دنیا');
  /// var x = 0.0;
  /// for (final g in result.glyphs) {
  ///   final path = font.getGlyphPath(g.glyphId);
  ///   canvas.save();
  ///   canvas.translate(x + g.xOffset, g.yOffset);
  ///   canvas.drawPath(path, paint);
  ///   canvas.restore();
  ///   x += g.xAdvance;
  /// }
  /// ```
  ShapeResult shapeBidi(
    String text, {
    Direction? base,
    String? language,
    List<String>? features,
    TextStyle? style,
  }) {
    _checkAlive();

    final baseLevel = switch (base) {
      Direction.ltr => 0,
      Direction.rtl => 1,
      _ => null,
    };
    final paragraphLevel = Bidi.paragraphLevel(text, baseLevel: baseLevel);

    if (text.isEmpty) {
      return ShapeResult(
        glyphs: const [],
        direction: paragraphLevel.isOdd ? Direction.rtl : Direction.ltr,
      );
    }

    final logicalRuns = Bidi.resolve(text, baseLevel: baseLevel);
    final visualRuns = Bidi.reorderVisual(logicalRuns);

    final glyphs = <ShapedGlyph>[];
    var lineHeight = 0.0;
    var ascender = 0.0;
    var descender = 0.0;

    for (final run in visualRuns) {
      final runText = text.substring(run.start, run.end);
      final runResult = shape(
        runText,
        direction: run.isRtl ? Direction.rtl : Direction.ltr,
        language: language,
        features: features,
        style: style,
      );
      if (lineHeight == 0.0) {
        lineHeight = runResult.lineHeight;
        ascender = runResult.ascender;
        descender = runResult.descender;
      }

      // Clusters from HarfBuzz are byte offsets within the run's substring;
      // shift them so they point back into the original string.
      final runByteOffset = utf8.encode(text.substring(0, run.start)).length;
      for (final g in runResult.glyphs) {
        glyphs.add(
          ShapedGlyph(
            glyphId: g.glyphId,
            cluster: g.cluster + runByteOffset,
            xAdvance: g.xAdvance,
            yAdvance: g.yAdvance,
            xOffset: g.xOffset,
            yOffset: g.yOffset,
          ),
        );
      }
    }

    return ShapeResult(
      glyphs: glyphs,
      direction: paragraphLevel.isOdd ? Direction.rtl : Direction.ltr,
      lineHeight: lineHeight,
      ascender: ascender,
      descender: descender,
    );
  }

  /// Returns the outline of the given [glyphId] as a [ui.Path].
  ///
  /// The coordinates are in the font's current scale. By default, this is
  /// [unitsPerEm] (font design units).
  ///
  /// Paths are cached per glyph id for the current scale. Draw callbacks are
  /// created once per font instance — calling this in a tight paint loop is
  /// cheap after the first miss.
  ///
  /// Do not mutate the returned path; apply transforms on the [Canvas] instead.
  ui.Path getGlyphPath(int glyphId) {
    _checkAlive();
    final cached = _pathCache[glyphId];
    if (cached != null) return cached;

    final path = ui.Path();
    _ensureDrawFuncs();
    _drawTarget = path;
    try {
      hb.fontDrawGlyph(_font, glyphId, _drawFuncs!, ffi.nullptr);
    } finally {
      _drawTarget = null;
    }

    _pathCache[glyphId] = path;
    return path;
  }

  void _ensureDrawFuncs() {
    if (_drawFuncs != null) return;

    // HarfBuzz uses a Y-up coordinate system (standard for fonts), but
    // Flutter/Skia uses Y-down. We flip the Y coordinates here so the
    // path is right-side up in Flutter.
    void moveTo(
      ffi.Pointer<hb_draw_funcs_t> dfuncs,
      ffi.Pointer<ffi.Void> drawData,
      ffi.Pointer<hb_draw_state_t> st,
      double x,
      double y,
      ffi.Pointer<ffi.Void> userData,
    ) {
      _drawTarget!.moveTo(x, -y);
    }

    void lineTo(
      ffi.Pointer<hb_draw_funcs_t> dfuncs,
      ffi.Pointer<ffi.Void> drawData,
      ffi.Pointer<hb_draw_state_t> st,
      double x,
      double y,
      ffi.Pointer<ffi.Void> userData,
    ) {
      _drawTarget!.lineTo(x, -y);
    }

    void quadraticTo(
      ffi.Pointer<hb_draw_funcs_t> dfuncs,
      ffi.Pointer<ffi.Void> drawData,
      ffi.Pointer<hb_draw_state_t> st,
      double cx,
      double cy,
      double x,
      double y,
      ffi.Pointer<ffi.Void> userData,
    ) {
      _drawTarget!.quadraticBezierTo(cx, -cy, x, -y);
    }

    void cubicTo(
      ffi.Pointer<hb_draw_funcs_t> dfuncs,
      ffi.Pointer<ffi.Void> drawData,
      ffi.Pointer<hb_draw_state_t> st,
      double c1x,
      double c1y,
      double c2x,
      double c2y,
      double x,
      double y,
      ffi.Pointer<ffi.Void> userData,
    ) {
      _drawTarget!.cubicTo(c1x, -c1y, c2x, -c2y, x, -y);
    }

    void closePath(
      ffi.Pointer<hb_draw_funcs_t> dfuncs,
      ffi.Pointer<ffi.Void> drawData,
      ffi.Pointer<hb_draw_state_t> st,
      ffi.Pointer<ffi.Void> userData,
    ) {
      _drawTarget!.close();
    }

    _moveCallable =
        ffi.NativeCallable<hb_draw_move_to_func_t>.isolateLocal(moveTo);
    _lineCallable =
        ffi.NativeCallable<hb_draw_line_to_func_t>.isolateLocal(lineTo);
    _quadCallable =
        ffi.NativeCallable<hb_draw_quadratic_to_func_t>.isolateLocal(
          quadraticTo,
        );
    _cubicCallable =
        ffi.NativeCallable<hb_draw_cubic_to_func_t>.isolateLocal(cubicTo);
    _closeCallable =
        ffi.NativeCallable<hb_draw_close_path_func_t>.isolateLocal(closePath);

    final dfuncs = hb.drawFuncsCreate();
    hb.drawFuncsSetMoveToFunc(
      dfuncs,
      _moveCallable!.nativeFunction,
      ffi.nullptr,
      ffi.nullptr,
    );
    hb.drawFuncsSetLineToFunc(
      dfuncs,
      _lineCallable!.nativeFunction,
      ffi.nullptr,
      ffi.nullptr,
    );
    hb.drawFuncsSetQuadraticToFunc(
      dfuncs,
      _quadCallable!.nativeFunction,
      ffi.nullptr,
      ffi.nullptr,
    );
    hb.drawFuncsSetCubicToFunc(
      dfuncs,
      _cubicCallable!.nativeFunction,
      ffi.nullptr,
      ffi.nullptr,
    );
    hb.drawFuncsSetClosePathFunc(
      dfuncs,
      _closeCallable!.nativeFunction,
      ffi.nullptr,
      ffi.nullptr,
    );
    _drawFuncs = dfuncs;
  }

  void _disposeDrawFuncs() {
    final dfuncs = _drawFuncs;
    if (dfuncs != null) {
      hb.drawFuncsDestroy(dfuncs);
      _drawFuncs = null;
    }
    _moveCallable?.close();
    _lineCallable?.close();
    _quadCallable?.close();
    _cubicCallable?.close();
    _closeCallable?.close();
    _moveCallable = null;
    _lineCallable = null;
    _quadCallable = null;
    _cubicCallable = null;
    _closeCallable = null;
    _drawTarget = null;
    _pathCache.clear();
  }

  /// Releases the native font and face. Safe to call more than once.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _disposeDrawFuncs();
    hb.fontDestroy(_font);
    hb.faceDestroy(_face);
  }

  void _checkAlive() {
    if (_disposed) {
      throw StateError('flutter_harfbuzz: HarfBuzzFont used after dispose()');
    }
  }
}
