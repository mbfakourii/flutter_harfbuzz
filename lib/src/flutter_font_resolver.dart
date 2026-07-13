import 'dart:convert' show json;
import 'dart:typed_data' show Uint8List;

import 'package:flutter/painting.dart' show FontStyle, FontWeight;
import 'package:flutter/services.dart' show rootBundle;

/// Bundled Noto Sans shipped with the plugin — used when no [TextStyle.fontFamily]
/// or manifest entry is available.
const bundledDefaultFontAsset =
    'packages/flutter_harfbuzz/assets/fonts/NotoSans-Regular.ttf';

/// Known Material / platform default families, tried in order when no
/// [TextStyle.fontFamily] is available.
const flutterDefaultFamilyCandidates = [
  'Roboto',
  'CupertinoSystemText',
  '.AppleSystemUIFont',
  'Segoe UI',
  'Helvetica Neue',
  'Arial',
];

/// Resolves and loads font bytes from Flutter's asset bundle.
abstract final class FlutterFontResolver {
  static List<Map<String, dynamic>>? _manifestCache;

  /// Clears the cached [FontManifest.json] (mainly for tests).
  static void clearCache() => _manifestCache = null;

  /// Loads [FontManifest.json] from the running app.
  static Future<List<Map<String, dynamic>>> loadManifest() async {
    if (_manifestCache != null) return _manifestCache!;
    final raw = await rootBundle.loadString('FontManifest.json');
    final decoded = json.decode(raw) as List<dynamic>;
    _manifestCache = [
      for (final entry in decoded) entry as Map<String, dynamic>,
    ];
    return _manifestCache!;
  }

  /// Loads raw font bytes for a family registered in [FontManifest.json].
  static Future<Uint8List> loadFamilyBytes(
    String family, {
    FontWeight? weight,
    FontStyle? style,
  }) async {
    final manifest = await loadManifest();
    final resolvedFamily = resolveFamilyName(manifest, family);
    if (resolvedFamily == null) {
      throw StateError(
        'flutter_harfbuzz: font family "$family" was not found in '
        'FontManifest.json. Register it under `flutter: fonts:` in your '
        'pubspec.yaml, or use HarfBuzzFont.load() / loadDefault().',
      );
    }

    return _loadFamilyFromManifest(
      manifest,
      resolvedFamily,
      weight: weight,
      style: style,
    );
  }

  /// Loads the plugin's bundled default font (Noto Sans).
  static Future<Uint8List> loadBundledDefaultBytes() async {
    final data = await rootBundle.load(bundledDefaultFontAsset);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  /// Loads Flutter's default text font when possible.
  ///
  /// Picks the first usable family from [FontManifest.json] (typically Roboto
  /// when `uses-material-design: true`), otherwise falls back to the plugin's
  /// bundled Noto Sans.
  static Future<Uint8List> loadFlutterDefaultBytes({
    FontWeight? weight,
    FontStyle? style,
  }) async {
    try {
      final manifest = await loadManifest();
      final family = pickDefaultManifestFamily(manifest);
      if (family != null) {
        return _loadFamilyFromManifest(
          manifest,
          family,
          weight: weight,
          style: style,
        );
      }
    } on Object {
      // FontManifest may be unavailable in some test/embed contexts.
    }
    return loadBundledDefaultBytes();
  }

  /// Picks the best default family registered in [manifest], skipping icon fonts.
  static String? pickDefaultManifestFamily(
    List<Map<String, dynamic>> manifest,
  ) {
    final families = [
      for (final entry in manifest)
        if (!isIconFontFamily(entry['family'] as String))
          entry['family'] as String,
    ];
    if (families.isEmpty) return null;

    for (final preferred in flutterDefaultFamilyCandidates) {
      if (families.contains(preferred)) return preferred;
      for (final family in families) {
        if (family.endsWith('/$preferred')) return family;
      }
    }

    return families.first;
  }

  static Future<Uint8List> _loadFamilyFromManifest(
    List<Map<String, dynamic>> manifest,
    String family, {
    FontWeight? weight,
    FontStyle? style,
  }) async {
    final entry = manifest.firstWhere((e) => e['family'] == family);
    final fonts =
        (entry['fonts'] as List<dynamic>).cast<Map<String, dynamic>>();
    if (fonts.isEmpty) {
      throw StateError(
        'flutter_harfbuzz: font family "$family" has no font assets.',
      );
    }

    final picked = pickFontDescriptor(fonts, weight: weight, style: style);
    final asset = picked['asset'] as String;
    final data = await rootBundle.load(asset);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  /// Resolves a manifest family name from a [TextStyle.fontFamily] value.
  static Future<String?> resolveTextStyleFamily(String? family) async {
    if (family == null || family.isEmpty) return null;
    final manifest = await loadManifest();
    return resolveFamilyName(manifest, family);
  }

  /// Finds the manifest entry whose [family] matches [name].
  ///
  /// Accepts both plain names (`Roboto`) and package-qualified names
  /// (`packages/my_pkg/Roboto`).
  static String? resolveFamilyName(
    List<Map<String, dynamic>> manifest,
    String name,
  ) {
    for (final entry in manifest) {
      if (entry['family'] == name) return name;
    }
    for (final entry in manifest) {
      final family = entry['family'] as String;
      if (family.endsWith('/$name')) return family;
    }
    return null;
  }

  /// Picks the closest font file for [weight] and [style] within a family.
  static Map<String, dynamic> pickFontDescriptor(
    List<Map<String, dynamic>> fonts, {
    FontWeight? weight,
    FontStyle? style,
  }) {
    final targetWeight = weight?.value ?? 400;
    final wantItalic = style == FontStyle.italic;

    Map<String, dynamic>? best;
    var bestDistance = 1 << 30;

    void consider(Map<String, dynamic> font) {
      final fontWeight = font['weight'] as int? ?? 400;
      final fontStyle = font['style'] as String? ?? 'normal';
      final isItalic = fontStyle == 'italic';
      if (wantItalic != isItalic) return;
      final distance = (fontWeight - targetWeight).abs();
      if (distance < bestDistance) {
        bestDistance = distance;
        best = font;
      }
    }

    for (final font in fonts) {
      consider(font);
    }

    // Relax the style filter if nothing matched.
    if (best == null) {
      bestDistance = 1 << 30;
      for (final font in fonts) {
        final fontWeight = font['weight'] as int? ?? 400;
        final distance = (fontWeight - targetWeight).abs();
        if (distance < bestDistance) {
          bestDistance = distance;
          best = font;
        }
      }
    }

    return best ?? fonts.first;
  }

  /// Whether [family] is an icon font that should not be used for text shaping.
  static bool isIconFontFamily(String family) {
    return family == 'MaterialIcons' ||
        family.contains('CupertinoIcons') ||
        family.contains('MaterialSymbols');
  }
}
