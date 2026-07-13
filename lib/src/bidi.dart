/// A compact implementation of the Unicode Bidirectional Algorithm (UAX #9),
/// used to split mixed left-to-right / right-to-left text into directional
/// runs before shaping.
///
/// HarfBuzz shapes a *single* run with a *single* direction — it does not do
/// bidi itself. So to render mixed text such as `hello سلام دنیا` correctly we
/// must first itemize it into runs, shape each run with its own direction, and
/// place the runs in visual order. That is what this file provides.
///
/// This is a pragmatic subset of the full algorithm: it handles a single
/// paragraph without explicit embedding/override/isolate controls, which covers
/// the vast majority of real-world text (Latin + Arabic/Persian/Hebrew + digits
/// and punctuation). Explicit formatting controls are treated as neutrals.
library;

/// Bidi character classes relevant to this implementation (a subset of UAX #9).
enum _BC {
  l, // Left-to-Right
  r, // Right-to-Left
  al, // Right-to-Left Arabic
  en, // European Number
  es, // European Number Separator
  et, // European Number Terminator
  an, // Arabic Number
  cs, // Common Number Separator
  nsm, // Nonspacing Mark
  bn, // Boundary Neutral
  b, // Paragraph Separator
  s, // Segment Separator
  ws, // Whitespace
  on_, // Other Neutral
}

/// A maximal run of text that shares a single bidi embedding [level].
class BidiRun {
  const BidiRun(this.start, this.end, this.level);

  /// Start index into the original string (UTF-16 code units), inclusive.
  final int start;

  /// End index into the original string (UTF-16 code units), exclusive.
  final int end;

  /// The resolved bidi embedding level. Even levels are left-to-right, odd
  /// levels are right-to-left.
  final int level;

  /// Whether this run should be shaped right-to-left.
  bool get isRtl => level.isOdd;

  @override
  String toString() => 'BidiRun($start..$end, level: $level)';
}

/// Unicode Bidirectional Algorithm helpers.
abstract final class Bidi {
  /// Resolves the paragraph embedding level for [text].
  ///
  /// If [baseLevel] is provided it is used directly (0 = LTR, 1 = RTL);
  /// otherwise it is derived from the first strong character (rule P2/P3),
  /// defaulting to LTR.
  static int paragraphLevel(String text, {int? baseLevel}) {
    if (baseLevel != null) return baseLevel;
    for (final cp in text.runes) {
      final t = _classify(cp);
      if (t == _BC.l) return 0;
      if (t == _BC.r || t == _BC.al) return 1;
    }
    return 0;
  }

  /// Splits [text] into directional runs in **logical** order.
  ///
  /// Pass [baseLevel] (0 = LTR, 1 = RTL) to force the paragraph direction, or
  /// leave it null to auto-detect from the text.
  static List<BidiRun> resolve(String text, {int? baseLevel}) {
    final cps = text.runes.toList(growable: false);
    final n = cps.length;
    if (n == 0) return const <BidiRun>[];

    final para = paragraphLevel(text, baseLevel: baseLevel);
    final sor = para.isOdd ? _BC.r : _BC.l;
    final eor = sor;

    final t = List<_BC>.generate(n, (i) => _classify(cps[i]), growable: false);

    // W1: NSM takes the type of the previous character (sor at the start).
    var prev = sor;
    for (var i = 0; i < n; i++) {
      if (t[i] == _BC.nsm) t[i] = prev == _BC.bn ? _BC.on_ : prev;
      prev = t[i];
    }

    // W2: EN becomes AN if the last strong type is AL.
    var lastStrong = sor;
    for (var i = 0; i < n; i++) {
      final ti = t[i];
      if (ti == _BC.l || ti == _BC.r || ti == _BC.al) {
        lastStrong = ti;
      } else if (ti == _BC.en && lastStrong == _BC.al) {
        t[i] = _BC.an;
      }
    }

    // W3: AL becomes R.
    for (var i = 0; i < n; i++) {
      if (t[i] == _BC.al) t[i] = _BC.r;
    }

    // W4: a single ES between two ENs becomes EN; a single CS between two
    // numbers of the same type becomes that type.
    for (var i = 1; i < n - 1; i++) {
      if (t[i] == _BC.es && t[i - 1] == _BC.en && t[i + 1] == _BC.en) {
        t[i] = _BC.en;
      } else if (t[i] == _BC.cs &&
          ((t[i - 1] == _BC.en && t[i + 1] == _BC.en) ||
              (t[i - 1] == _BC.an && t[i + 1] == _BC.an))) {
        t[i] = t[i - 1];
      }
    }

    // W5: a sequence of ET adjacent to EN becomes EN.
    for (var i = 0; i < n; i++) {
      if (t[i] != _BC.et) continue;
      var j = i;
      while (j < n && t[j] == _BC.et) {
        j++;
      }
      final before = i > 0 && t[i - 1] == _BC.en;
      final after = j < n && t[j] == _BC.en;
      if (before || after) {
        for (var k = i; k < j; k++) {
          t[k] = _BC.en;
        }
      }
      i = j - 1;
    }

    // W6: remaining separators/terminators become ON.
    for (var i = 0; i < n; i++) {
      if (t[i] == _BC.es || t[i] == _BC.et || t[i] == _BC.cs) t[i] = _BC.on_;
    }

    // W7: EN becomes L if the last strong type is L.
    lastStrong = sor;
    for (var i = 0; i < n; i++) {
      final ti = t[i];
      if (ti == _BC.l || ti == _BC.r) {
        lastStrong = ti;
      } else if (ti == _BC.en && lastStrong == _BC.l) {
        t[i] = _BC.l;
      }
    }

    // N1/N2: resolve neutral and isolate-formatting runs.
    for (var i = 0; i < n; i++) {
      if (!_isNeutral(t[i])) continue;
      var j = i;
      while (j < n && _isNeutral(t[j])) {
        j++;
      }
      final left = _neutralDir(i > 0 ? t[i - 1] : sor);
      final right = _neutralDir(j < n ? t[j] : eor);
      // N1: same direction on both sides -> that direction.
      // N2: otherwise the embedding (paragraph) direction.
      final resolved =
          (left == right) ? left : (para.isOdd ? _BC.r : _BC.l);
      for (var k = i; k < j; k++) {
        t[k] = resolved;
      }
      i = j - 1;
    }

    // I1/I2: implicit levels.
    final levels = List<int>.filled(n, para);
    for (var i = 0; i < n; i++) {
      final ti = t[i];
      if (para.isEven) {
        if (ti == _BC.r) {
          levels[i] = para + 1;
        } else if (ti == _BC.an || ti == _BC.en) {
          levels[i] = para + 2;
        }
      } else {
        if (ti == _BC.l || ti == _BC.an || ti == _BC.en) {
          levels[i] = para + 1;
        }
      }
    }

    // UTF-16 index of each code point, so runs can index back into the string.
    final u16 = List<int>.filled(n + 1, 0);
    var idx = 0;
    for (var i = 0; i < n; i++) {
      u16[i] = idx;
      idx += cps[i] > 0xFFFF ? 2 : 1;
    }
    u16[n] = idx;

    final runs = <BidiRun>[];
    var i = 0;
    while (i < n) {
      final lvl = levels[i];
      var j = i;
      while (j < n && levels[j] == lvl) {
        j++;
      }
      runs.add(BidiRun(u16[i], u16[j], lvl));
      i = j;
    }
    return runs;
  }

  /// Reorders [runs] (in logical order) into **visual**, left-to-right order,
  /// per rule L2.
  static List<BidiRun> reorderVisual(List<BidiRun> runs) {
    if (runs.isEmpty) return runs;
    var maxLevel = 0;
    var minOdd = 1 << 30;
    for (final r in runs) {
      if (r.level > maxLevel) maxLevel = r.level;
      if (r.level.isOdd && r.level < minOdd) minOdd = r.level;
    }
    final result = List<BidiRun>.of(runs);
    for (var level = maxLevel; level >= minOdd; level--) {
      var i = 0;
      while (i < result.length) {
        if (result[i].level >= level) {
          var j = i;
          while (j < result.length && result[j].level >= level) {
            j++;
          }
          final reversed = result.sublist(i, j).reversed.toList();
          result.replaceRange(i, j, reversed);
          i = j;
        } else {
          i++;
        }
      }
    }
    return result;
  }

  static bool _isNeutral(_BC t) =>
      t == _BC.b || t == _BC.s || t == _BC.ws || t == _BC.on_ || t == _BC.bn;

  static _BC _neutralDir(_BC t) {
    if (t == _BC.l) return _BC.l;
    // For neutral resolution, numbers are treated as R.
    if (t == _BC.r || t == _BC.en || t == _BC.an) return _BC.r;
    return _BC.l;
  }

  /// Classifies a code point into its (subset) bidi class.
  static _BC _classify(int cp) {
    // Directional marks and explicit-formatting controls.
    switch (cp) {
      case 0x200E: // LEFT-TO-RIGHT MARK
        return _BC.l;
      case 0x200F: // RIGHT-TO-LEFT MARK
        return _BC.r;
      case 0x061C: // ARABIC LETTER MARK
        return _BC.al;
    }
    // Embedding / override / isolate controls -> treat as boundary neutral.
    if ((cp >= 0x202A && cp <= 0x202E) || (cp >= 0x2066 && cp <= 0x2069)) {
      return _BC.bn;
    }

    // Whitespace / separators.
    if (cp == 0x0009 || cp == 0x000B || cp == 0x001F) return _BC.s;
    if (cp == 0x000A ||
        cp == 0x000D ||
        cp == 0x001C ||
        cp == 0x001D ||
        cp == 0x001E ||
        cp == 0x0085 ||
        cp == 0x2029) {
      return _BC.b;
    }
    if (cp == 0x0020 ||
        cp == 0x000C ||
        (cp >= 0x2000 && cp <= 0x200A) ||
        cp == 0x2028 ||
        cp == 0x205F ||
        cp == 0x3000) {
      return _BC.ws;
    }

    // European numbers and their separators/terminators.
    if (cp >= 0x0030 && cp <= 0x0039) return _BC.en;
    if (cp >= 0x06F0 && cp <= 0x06F9) return _BC.en; // Persian (extended) digits
    if (cp == 0x002B || cp == 0x002D) return _BC.es;
    if (cp == 0x0023 ||
        cp == 0x0024 ||
        cp == 0x0025 ||
        (cp >= 0x00A2 && cp <= 0x00A5) ||
        cp == 0x00B0 ||
        cp == 0x066A) {
      return _BC.et;
    }
    if (cp == 0x002C ||
        cp == 0x002E ||
        cp == 0x002F ||
        cp == 0x003A ||
        cp == 0x00A0 ||
        cp == 0x060C) {
      return _BC.cs;
    }

    // Arabic numbers.
    if ((cp >= 0x0600 && cp <= 0x0605) ||
        (cp >= 0x0660 && cp <= 0x0669) ||
        cp == 0x066B ||
        cp == 0x066C ||
        cp == 0x06DD) {
      return _BC.an;
    }

    // Arabic nonspacing marks.
    if ((cp >= 0x0610 && cp <= 0x061A) ||
        (cp >= 0x064B && cp <= 0x065F) ||
        cp == 0x0670 ||
        (cp >= 0x06D6 && cp <= 0x06DC) ||
        (cp >= 0x06DF && cp <= 0x06E4) ||
        (cp >= 0x06E7 && cp <= 0x06E8) ||
        (cp >= 0x06EA && cp <= 0x06ED) ||
        cp == 0x0711 ||
        (cp >= 0x0730 && cp <= 0x074A) ||
        (cp >= 0x07EB && cp <= 0x07F3) ||
        (cp >= 0x0816 && cp <= 0x0819) ||
        (cp >= 0x08E3 && cp <= 0x08FF)) {
      return _BC.nsm;
    }

    // Hebrew nonspacing points.
    if ((cp >= 0x0591 && cp <= 0x05BD) ||
        cp == 0x05BF ||
        cp == 0x05C1 ||
        cp == 0x05C2 ||
        cp == 0x05C4 ||
        cp == 0x05C5 ||
        cp == 0x05C7 ||
        (cp >= 0xFB1E && cp <= 0xFB1E)) {
      return _BC.nsm;
    }

    // Hebrew and other strong R letters.
    if ((cp >= 0x0590 && cp <= 0x05FF) ||
        (cp >= 0x07C0 && cp <= 0x089F) || // NKo, Samaritan, Mandaic
        (cp >= 0xFB1D && cp <= 0xFB4F)) {
      return _BC.r;
    }

    // Arabic and other strong AL letters.
    if ((cp >= 0x0600 && cp <= 0x06FF) ||
        (cp >= 0x0700 && cp <= 0x074F) || // Syriac
        (cp >= 0x0750 && cp <= 0x077F) || // Arabic Supplement
        (cp >= 0x0780 && cp <= 0x07BF) || // Thaana
        (cp >= 0x08A0 && cp <= 0x08FF) || // Arabic Extended-A
        (cp >= 0xFB50 && cp <= 0xFDFF) || // Arabic Presentation Forms-A
        (cp >= 0xFE70 && cp <= 0xFEFF)) {
      // Arabic Presentation Forms-B
      return _BC.al;
    }

    // Everything else: treat common punctuation/symbols as neutral, letters as
    // left-to-right.
    if (_isNeutralCodePoint(cp)) return _BC.on_;
    return _BC.l;
  }

  /// Rough check for punctuation/symbol code points that act as neutrals.
  static bool _isNeutralCodePoint(int cp) {
    // ASCII punctuation and symbols.
    if ((cp >= 0x0021 && cp <= 0x002F) ||
        (cp >= 0x003B && cp <= 0x0040) ||
        (cp >= 0x005B && cp <= 0x0060) ||
        (cp >= 0x007B && cp <= 0x007E)) {
      return true;
    }
    // General punctuation block (dashes, quotes, bullets, ...).
    if (cp >= 0x2010 && cp <= 0x2027) return true;
    if (cp >= 0x2030 && cp <= 0x205E) return true;
    return false;
  }
}
