/// Text direction passed to HarfBuzz.
///
/// The integer [value] of each entry matches HarfBuzz's `hb_direction_t` enum
/// so it can be sent straight across FFI. Pass one of these to
/// [HarfBuzzFont.shape], or omit the argument to let HarfBuzz guess the
/// direction from the text.
enum Direction {
  /// Left to right (e.g. Latin, Cyrillic, CJK horizontal).
  ltr(4),

  /// Right to left (e.g. Arabic, Persian, Hebrew).
  rtl(5),

  /// Top to bottom (vertical).
  ttb(6),

  /// Bottom to top (vertical).
  btt(7);

  const Direction(this.value);

  /// The raw `hb_direction_t` value.
  final int value;

  /// Whether this direction is horizontal ([ltr] or [rtl]).
  bool get isHorizontal => this == ltr || this == rtl;

  /// Whether this direction is vertical ([ttb] or [btt]).
  bool get isVertical => this == ttb || this == btt;

  /// Maps a raw `hb_direction_t` value back to a [Direction].
  ///
  /// HarfBuzz uses `0` for "invalid"; any value it does not recognise falls
  /// back to [ltr].
  static Direction fromValue(int value) {
    switch (value) {
      case 5:
        return Direction.rtl;
      case 6:
        return Direction.ttb;
      case 7:
        return Direction.btt;
      default:
        return Direction.ltr;
    }
  }
}

/// One shaped glyph produced by HarfBuzz.
///
/// Positions are expressed in the font's current scale. By default a font's
/// scale equals its units-per-em, so advances/offsets are in font design
/// units; call [HarfBuzzFont.setScale] to work in another unit (e.g. pixels).
class ShapedGlyph {
  const ShapedGlyph({
    required this.glyphId,
    required this.cluster,
    required this.xAdvance,
    required this.yAdvance,
    required this.xOffset,
    required this.yOffset,
  });

  /// Glyph index inside the font (after substitution/ligation).
  final int glyphId;

  /// Index back into the source text. For text added as UTF-8 this is the
  /// byte offset of the cluster the glyph belongs to.
  final int cluster;

  /// How far to advance the pen on the x axis after drawing this glyph.
  final double xAdvance;

  /// How far to advance the pen on the y axis after drawing this glyph.
  final double yAdvance;

  /// x offset to apply when positioning this glyph (does not move the pen).
  final double xOffset;

  /// y offset to apply when positioning this glyph (does not move the pen).
  final double yOffset;

  @override
  String toString() =>
      'ShapedGlyph(glyph: $glyphId, cluster: $cluster, '
      'xAdvance: $xAdvance, yAdvance: $yAdvance, '
      'xOffset: $xOffset, yOffset: $yOffset)';
}

/// The result of shaping a run of text.
class ShapeResult {
  const ShapeResult({
    required this.glyphs,
    required this.direction,
    this.lineHeight = 0,
    this.ascender = 0,
    this.descender = 0,
  });

  /// The shaped glyphs, in visual order.
  final List<ShapedGlyph> glyphs;

  /// The resolved direction the run was shaped with.
  final Direction direction;

  /// The suggested line height (ascender - descender + line gap) in the same
  /// units as glyph advances.
  final double lineHeight;

  /// Distance from the baseline to the top of the line box (positive), in the
  /// same units as glyph advances. Use as the Y origin when drawing glyph
  /// paths whose baseline sits at y = 0.
  final double ascender;

  /// Distance from the baseline to the bottom of the line box. HarfBuzz reports
  /// this as a negative number in design units; after scaling it stays <= 0.
  final double descender;

  /// Number of glyphs in the run.
  int get length => glyphs.length;

  /// Sum of all glyph x advances — the total width of the run.
  double get totalXAdvance =>
      glyphs.fold(0.0, (sum, glyph) => sum + glyph.xAdvance);

  /// Sum of all glyph y advances — the total height of a vertical run.
  double get totalYAdvance =>
      glyphs.fold(0.0, (sum, glyph) => sum + glyph.yAdvance);

  @override
  String toString() =>
      'ShapeResult(${glyphs.length} glyphs, direction: $direction)';
}
