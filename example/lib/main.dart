import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:flutter_harfbuzz/flutter_harfbuzz.dart';

void main() {
  runApp(const MyApp());
}

/// A text run to shape in the demo.
class _Sample {
  const _Sample({
    required this.label,
    required this.text,
    this.direction,
    this.script,
    this.language,
  });

  final String label;
  final String text;
  final Direction? direction;
  final String? script;
  final String? language;
}

const List<_Sample> _samples = [
  _Sample(
    label: 'Persian (RTL)',
    text: 'سلام دنیا',
    direction: Direction.rtl,
    script: 'Arab',
    language: 'fa',
  ),
  _Sample(
    label: 'Arabic ligatures (RTL)',
    text: 'لا إله إلا الله',
    direction: Direction.rtl,
    script: 'Arab',
    language: 'ar',
  ),
  _Sample(
    label: 'Latin (LTR)',
    text: 'Hello, World!',
    direction: Direction.ltr,
    script: 'Latn',
    language: 'en',
  ),
  _Sample(label: 'Auto-detected (no hints)', text: 'فارسی ۱۴۰۳'),
];

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final Future<List<_ShapedSample>> _future = _loadAndShape();

  Future<List<_ShapedSample>> _loadAndShape() async {
    final font = await HarfBuzzFont.load();
    try {
      final results = [
        for (final sample in _samples)
          _ShapedSample(
            sample: sample,
            result: font.shape(
              sample.text,
              direction: sample.direction,
              script: sample.script,
              language: sample.language,
            ),
            unitsPerEm: font.unitsPerEm,
          ),
      ];
      // Print to the console so the shaping result can be verified at runtime
      // (e.g. via `flutter run` / logcat) without reading the UI.
      debugPrint('HB_DEMO HarfBuzz version: ${HarfBuzz.version}');
      for (final s in results) {
        debugPrint(
          'HB_DEMO ${s.sample.label}: ${s.result.length} glyphs '
          'dir=${s.result.direction.name} '
          'glyphIds=${s.result.glyphs.map((g) => g.glyphId).toList()}',
        );
      }
      return results;
    } finally {
      font.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'flutter_harfbuzz',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: Scaffold(
        appBar: AppBar(
          title: const Text('flutter_harfbuzz'),
          actions: [
            Builder(
              builder: (context) {
                return IconButton(
                  icon: const Icon(Icons.palette),
                  tooltip: 'Shadow Text Demo',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const _ShadowTextDemo(),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
        body: FutureBuilder<List<_ShapedSample>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Error: ${snapshot.error}'),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final shaped = snapshot.data!;
            return ListView(
              padding: const EdgeInsets.all(12),
              children: [
                _VersionCard(unitsPerEm: shaped.first.unitsPerEm),
                for (final s in shaped) _SampleCard(shaped: s),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ShapedSample {
  const _ShapedSample({
    required this.sample,
    required this.result,
    required this.unitsPerEm,
  });

  final _Sample sample;
  final ShapeResult result;
  final int unitsPerEm;
}

class _VersionCard extends StatelessWidget {
  const _VersionCard({required this.unitsPerEm});

  final int unitsPerEm;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'HarfBuzz ${HarfBuzz.version}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'Font units-per-em: $unitsPerEm  •  shaped natively via dart:ffi',
            ),
          ],
        ),
      ),
    );
  }
}

class _SampleCard extends StatelessWidget {
  const _SampleCard({required this.shaped});

  final _ShapedSample shaped;

  @override
  Widget build(BuildContext context) {
    final result = shaped.result;
    final isRtl = result.direction == Direction.rtl;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              shaped.sample.label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            // Visual rendering (uses Flutter's own text engine with the same
            // font, just so you can see the string the demo shaped).
            Align(
              alignment: isRtl ? Alignment.centerRight : Alignment.centerLeft,
              child: Text(
                shaped.sample.text,
                textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 32),
              ),
            ),
            const Divider(height: 24),
            Text(
              '${result.length} glyphs  •  total advance '
              '${result.totalXAdvance.toStringAsFixed(0)} units  •  '
              'direction ${result.direction.name}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            // The actual HarfBuzz output: one row per shaped glyph.
            Table(
              columnWidths: const {
                0: FlexColumnWidth(2),
                1: FlexColumnWidth(2),
                2: FlexColumnWidth(2),
                3: FlexColumnWidth(2),
              },
              border: TableBorder.all(
                color: Theme.of(context).dividerColor,
                width: 0.5,
              ),
              children: [
                const TableRow(
                  decoration: BoxDecoration(color: Color(0x11000000)),
                  children: [
                    _Cell('glyph', header: true),
                    _Cell('cluster', header: true),
                    _Cell('xAdv', header: true),
                    _Cell('xOff', header: true),
                  ],
                ),
                for (final g in result.glyphs)
                  TableRow(
                    children: [
                      _Cell('${g.glyphId}'),
                      _Cell('${g.cluster}'),
                      _Cell(g.xAdvance.toStringAsFixed(0)),
                      _Cell(g.xOffset.toStringAsFixed(0)),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.text, {this.header = false});

  final String text;
  final bool header;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Text(
        text,
        style: TextStyle(
          fontFeatures: const [FontFeature.tabularFigures()],
          fontWeight: header ? FontWeight.bold : FontWeight.normal,
          fontSize: 13,
        ),
      ),
    );
  }
}

/// The animation effects the Shadow Text Demo can play on the shaped glyphs.
enum _AnimationPreset {
  float('Float', Icons.height),
  slideOut('Slide out', Icons.arrow_forward),
  wave('Wave', Icons.graphic_eq),
  scatter('Scatter', Icons.blur_on),
  fade('Fade', Icons.opacity),
  fall('Fall', Icons.arrow_downward),
  shatter('Shatter', Icons.bolt),
  spin('Spin', Icons.rotate_right),
  pop('Pop', Icons.zoom_out_map),
  typewriter('Typewriter', Icons.keyboard),
  jump('Jump', Icons.arrow_upward),
  glassBreak('Glass break', Icons.broken_image);

  const _AnimationPreset(this.label, this.icon);

  final String label;
  final IconData icon;
}

class _ShadowTextDemo extends StatefulWidget {
  const _ShadowTextDemo();

  @override
  State<_ShadowTextDemo> createState() => _ShadowTextDemoState();
}

class _ShadowTextDemoState extends State<_ShadowTextDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  /// Font labels in the demo UI mapped to [FontManifest.json] family names.
  /// `null` means Flutter's default font (Roboto / bundled Noto Sans).
  final Map<String, String?> _availableFonts = {
    'Default': null,
    'Vazirmatn': 'Vazirmatn',
    'Arial': 'Arial',
    'Times': 'Times',
    'Tahoma': 'Tahoma',
  };

  late String _selectedFont = 'Default';
  String _text = 'سلام دنیا hello';
  Direction? _forcedDirection;
  double _fontSize = 60.0;
  double _fontWeight = 400.0;
  double _letterSpacing = 0.0;
  double _blurSigma = 10.0;
  double _animationSpeed = 1.0;
  _AnimationPreset _animation = _AnimationPreset.float;

  _ShapedPaths? _shapedData;
  String _error = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _controller.stop();
    _loadAndShape();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadAndShape() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final family = _availableFonts[_selectedFont];
      final font = family == null
          ? await HarfBuzzFont.load()
          : await HarfBuzzFont.loadFamily(family);
      try {
        // shapeBidi() itemizes mixed LTR/RTL text into directional runs and
        // returns the glyphs in visual (left-to-right) order, so the painter
        // below can simply advance the pen from left to right. The Direction
        // selector controls the base (paragraph) direction; "Auto" (null) lets
        // the algorithm detect it from the text.
        final result = font.shapeBidi(
          _text,
          base: _forcedDirection,
          style: TextStyle(
            fontSize: _fontSize,
            fontWeight: FontWeight
                .values[((_fontWeight / 100).round() - 1).clamp(0, 8)],
            letterSpacing: _letterSpacing,
          ),
        );
        final paths = [
          for (final g in result.glyphs) font.getGlyphPath(g.glyphId),
        ];
        // Pre-cut each glyph into shards for the "Glass break" effect. Seeded
        // per glyph so the cracks are stable across frames but differ per letter.
        final shards = [
          for (var i = 0; i < paths.length; i++)
            _fragmentGlyph(paths[i], math.Random(i * 2654435761 & 0x7fffffff)),
        ];
        setState(() {
          _shapedData = _ShapedPaths(
            result: result,
            paths: paths,
            unitsPerEm: font.unitsPerEm,
            shards: shards,
          );
          _loading = false;
        });
      } finally {
        font.dispose();
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shadow Text Demo'),
        actions: [
          IconButton(
            icon: Icon(
              _controller.isAnimating ? Icons.pause : Icons.play_arrow,
            ),
            tooltip: _controller.isAnimating ? 'Pause' : 'Play',
            onPressed: () {
              setState(() {
                if (_controller.isAnimating) {
                  _controller.stop();
                } else {
                  _controller.repeat(reverse: true);
                }
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.replay),
            tooltip: 'Reset',
            onPressed: () {
              setState(() {
                _controller.stop();
                _controller.reset();
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error.isNotEmpty
                ? Center(child: Text(_error))
                : Center(
                    child: FittedBox(
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, child) {
                          return CustomPaint(
                            size: const Size(600, 300),
                            painter: _ShadowTextPainter(
                              _shapedData!,
                              _controller.value,
                              _blurSigma,
                              _animation,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
          ),
          _buildControls(),
        ],
      ),
    );
  }

  Widget _buildControls() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Theme.of(
        context,
      ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildTextInput(),
          const SizedBox(height: 8),
          _buildDirectionSelector(),
          const SizedBox(height: 8),
          _buildFontSelector(),
          const SizedBox(height: 8),
          _buildAnimationSelector(),
          const SizedBox(height: 8),
          _buildSlider('Font Size', _fontSize, 20, 200, (v) => _fontSize = v),
          _buildSlider(
            'Weight',
            _fontWeight,
            100,
            900,
            (v) => _fontWeight = v,
            divisions: 8,
          ),
          _buildSlider(
            'Spacing',
            _letterSpacing,
            -10,
            50,
            (v) => _letterSpacing = v,
          ),
          _buildSlider('Blur', _blurSigma, 0, 50, (v) => _blurSigma = v),
        ],
      ),
    );
  }

  Widget _buildTextInput() {
    return TextField(
      decoration: const InputDecoration(
        labelText: 'Text',
        border: OutlineInputBorder(),
        isDense: true,
      ),
      onChanged: (v) {
        _text = v;
        _loadAndShape();
      },
      controller: TextEditingController(text: _text)
        ..selection = TextSelection.collapsed(offset: _text.length),
    );
  }

  Widget _buildDirectionSelector() {
    return Row(
      children: [
        SizedBox(
          width: 80,
          child: Text(
            'Direction',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        Expanded(
          child: SegmentedButton<Direction?>(
            segments: const [
              ButtonSegment(value: null, label: Text('Auto')),
              ButtonSegment(value: Direction.ltr, label: Text('LTR')),
              ButtonSegment(value: Direction.rtl, label: Text('RTL')),
            ],
            selected: {_forcedDirection},
            onSelectionChanged: (newSelection) {
              setState(() {
                _forcedDirection = newSelection.first;
              });
              _loadAndShape();
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFontSelector() {
    return Row(
      children: [
        SizedBox(
          width: 80,
          child: Text('Font', style: Theme.of(context).textTheme.bodySmall),
        ),
        Expanded(
          child: SegmentedButton<String>(
            segments: _availableFonts.keys
                .map((f) => ButtonSegment(value: f, label: Text(f)))
                .toList(),
            selected: {_selectedFont},
            onSelectionChanged: (newSelection) {
              setState(() {
                _selectedFont = newSelection.first;
              });
              _loadAndShape();
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAnimationSelector() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              'Animation',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ),
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final preset in _AnimationPreset.values)
                ChoiceChip(
                  label: Text(preset.label),
                  avatar: Icon(preset.icon, size: 18),
                  selected: _animation == preset,
                  onSelected: (_) => _playAnimation(preset),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// Selects an animation preset and (re)starts playback from the beginning, so
  /// tapping a chip immediately plays that effect.
  void _playAnimation(_AnimationPreset preset) {
    setState(() {
      _animation = preset;
      _controller
        ..reset()
        ..repeat(reverse: true);
    });
  }

  Widget _buildSlider(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged, {
    int? divisions,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 80,
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        Expanded(
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            label: value.round().toString(),
            onChanged: (v) {
              setState(() => onChanged(v));
              _loadAndShape();
            },
          ),
        ),
        Text(
          value.round().toString(),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _ShapedPaths {
  _ShapedPaths({
    required this.result,
    required this.paths,
    required this.unitsPerEm,
    required this.shards,
  });

  final ShapeResult result;
  final List<ui.Path> paths;
  final int unitsPerEm;

  /// For the "Glass break" effect: each glyph's outline pre-cut into shards.
  /// Parallel to [paths] (one list of shards per glyph).
  final List<List<_Shard>> shards;
}

/// One fragment of a shattered glyph outline.
class _Shard {
  _Shard(this.path, this.center, this.direction, this.spin);

  /// The shard geometry, in the glyph's local coordinate space.
  final ui.Path path;

  /// Centroid of the shard (used as the rotation pivot).
  final Offset center;

  /// Unit-ish vector pointing away from the glyph centre — the direction this
  /// shard flies off in.
  final Offset direction;

  /// Signed spin factor so shards tumble differently.
  final double spin;
}

/// Cuts a glyph outline into glass-like shards.
///
/// The glyph's bounding box is divided into radial cells (rings × sectors)
/// around an impact point, and each cell is intersected with the glyph path via
/// [ui.Path.combine]. The union of the shards is exactly the original glyph, so
/// at rest they reassemble seamlessly; animating each shard outward makes the
/// letter look like breaking glass.
List<_Shard> _fragmentGlyph(ui.Path glyph, math.Random rng) {
  final bounds = glyph.getBounds();
  if (bounds.isEmpty) return const [];

  final center = bounds.center;
  final maxRadius =
      math.sqrt(bounds.width * bounds.width + bounds.height * bounds.height) /
          2 +
      4;

  // Random sectors (rays) and rings, so no two glyphs crack the same way.
  const sectorCount = 8;
  final rayAngles = <double>[
    for (var s = 0; s < sectorCount; s++)
      (s + rng.nextDouble() * 0.7) / sectorCount * 2 * math.pi,
  ]..sort();
  final ringRadii = <double>[
    0,
    maxRadius * (0.35 + rng.nextDouble() * 0.15),
    maxRadius,
  ];

  final shards = <_Shard>[];
  for (var s = 0; s < rayAngles.length; s++) {
    final a0 = rayAngles[s];
    final a1 =
        rayAngles[(s + 1) % rayAngles.length] +
        (s + 1 == rayAngles.length ? 2 * math.pi : 0);
    for (var r = 0; r < ringRadii.length - 1; r++) {
      final r0 = ringRadii[r];
      final r1 = ringRadii[r + 1];

      final cell = ui.Path();
      Offset polar(double radius, double angle) => Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (r0 == 0) {
        // Innermost cell is a triangle from the impact point.
        final p1 = polar(r1, a0);
        final p2 = polar(r1, a1);
        cell
          ..moveTo(center.dx, center.dy)
          ..lineTo(p1.dx, p1.dy)
          ..lineTo(p2.dx, p2.dy)
          ..close();
      } else {
        final p1 = polar(r0, a0);
        final p2 = polar(r1, a0);
        final p3 = polar(r1, a1);
        final p4 = polar(r0, a1);
        cell
          ..moveTo(p1.dx, p1.dy)
          ..lineTo(p2.dx, p2.dy)
          ..lineTo(p3.dx, p3.dy)
          ..lineTo(p4.dx, p4.dy)
          ..close();
      }

      final fragment = ui.Path.combine(ui.PathOperation.intersect, glyph, cell);
      final fb = fragment.getBounds();
      if (fb.isEmpty || fb.width < 0.5 || fb.height < 0.5) continue;

      final fc = fb.center;
      var dir = fc - center;
      if (dir.distance < 0.001) dir = const Offset(0, -1);
      dir = dir / dir.distance;
      shards.add(_Shard(fragment, fc, dir, rng.nextDouble() * 2 - 1));
    }
  }
  return shards;
}

/// Per-glyph transform + opacity produced by an animation preset.
class _GlyphAnim {
  const _GlyphAnim({
    this.dx = 0,
    this.dy = 0,
    this.opacity = 1,
    this.rotation = 0,
    this.scale = 1,
  });

  final double dx;
  final double dy;
  final double opacity;

  /// Rotation in radians, applied around the glyph's own centre.
  final double rotation;

  /// Uniform scale, applied around the glyph's own centre.
  final double scale;
}

class _ShadowTextPainter extends CustomPainter {
  _ShadowTextPainter(
    this.data,
    this.animationValue,
    this.blurSigma,
    this.preset,
  );

  final _ShapedPaths data;
  final double animationValue;
  final double blurSigma;
  final _AnimationPreset preset;

  /// Deterministic pseudo-random value in [0, 1) for a given glyph [index], so
  /// the scatter effect is stable frame-to-frame.
  double _noise(int index) {
    final x = math.sin(index * 12.9898) * 43758.5453;
    return x - x.floorToDouble();
  }

  _GlyphAnim _animFor(int i, int count, Size size) {
    final t = animationValue;
    switch (preset) {
      case _AnimationPreset.float:
        return _GlyphAnim(dy: t * 20.0);
      case _AnimationPreset.slideOut:
        // All glyphs fly off to the right, slightly staggered so they trail.
        final distance = t * (size.width * 0.6 + i * 18.0);
        return _GlyphAnim(
          dx: distance,
          opacity: (1.0 - t * 0.6).clamp(0.0, 1.0),
        );
      case _AnimationPreset.wave:
        return _GlyphAnim(dy: math.sin(i * 0.6 + t * 2 * math.pi) * 26.0);
      case _AnimationPreset.scatter:
        final angle = _noise(i) * 2 * math.pi;
        final distance = t * 220.0;
        return _GlyphAnim(
          dx: math.cos(angle) * distance,
          dy: math.sin(angle) * distance,
          opacity: (1.0 - t * 0.5).clamp(0.0, 1.0),
        );
      case _AnimationPreset.fade:
        return _GlyphAnim(dy: t * 8.0, opacity: (1.0 - t).clamp(0.05, 1.0));
      case _AnimationPreset.fall:
        // Letters accelerate downwards (gravity) while tumbling, then fade near
        // the bottom.
        final spin = _noise(i) - 0.5;
        return _GlyphAnim(
          dx: spin * t * 60.0,
          dy: t * t * 280.0,
          rotation: spin * t * 3.2,
          opacity: t < 0.7 ? 1.0 : (1.0 - (t - 0.7) / 0.3).clamp(0.0, 1.0),
        );
      case _AnimationPreset.shatter:
        // Letters break apart, fly outwards with gravity, spin and shrink away.
        final angle = _noise(i) * 2 * math.pi;
        return _GlyphAnim(
          dx: math.cos(angle) * t * 170.0,
          dy: math.sin(angle) * t * 120.0 + t * t * 240.0,
          rotation: (_noise(i + 7) - 0.5) * t * 9.0,
          scale: (1.0 - t * 0.45).clamp(0.1, 1.0),
          opacity: (1.0 - t * 0.7).clamp(0.0, 1.0),
        );
      case _AnimationPreset.spin:
        return _GlyphAnim(
          rotation: t * 2 * math.pi,
          dy: math.sin(t * math.pi) * -12.0,
        );
      case _AnimationPreset.pop:
        // A staggered scale pulse that ripples across the glyphs.
        final pulse = math.sin((t * 2 * math.pi) - i * 0.5).clamp(0.0, 1.0);
        return _GlyphAnim(scale: 1.0 + pulse * 0.6, dy: pulse * -14.0);
      case _AnimationPreset.typewriter:
        // Reveal glyphs one after another from the left.
        final reveal = (t * (count + 4) - i).clamp(0.0, 1.0);
        return _GlyphAnim(
          opacity: reveal,
          dy: (1.0 - reveal) * -16.0,
          scale: 0.6 + reveal * 0.4,
        );
      case _AnimationPreset.jump:
        // A wave of hops travelling across the word.
        final hop = math.max(0.0, math.sin((t * 2 * math.pi) - i * 0.6));
        return _GlyphAnim(dy: -hop * 45.0, scale: 1.0 + hop * 0.15);
      case _AnimationPreset.glassBreak:
        // The glyph is drawn as shards (see _paintShards), so it needs no
        // whole-glyph transform.
        return const _GlyphAnim();
    }
  }

  /// Draws a shattered glyph: each shard flies away from the glyph centre with
  /// gravity, tumbles, and fades. At rest (t == 0) the shards reassemble into
  /// the intact letter.
  void _paintShards(Canvas canvas, List<_Shard> shards, Color color) {
    final t = animationValue;
    final opacity = (1.0 - t * 0.65).clamp(0.0, 1.0);
    for (final s in shards) {
      canvas.save();
      final fly = s.direction * (t * 140.0);
      final gravity = t * t * 240.0;
      canvas.translate(fly.dx, fly.dy + gravity);

      // Tumble around the shard's own centroid.
      canvas.translate(s.center.dx, s.center.dy);
      canvas.rotate(s.spin * t * 5.0);
      canvas.translate(-s.center.dx, -s.center.dy);

      // Shadow.
      canvas.save();
      canvas.translate(5, 5);
      canvas.drawPath(
        s.path,
        Paint()
          ..color = color.withValues(alpha: 0.5 * opacity)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma),
      );
      canvas.restore();

      // Shard fill.
      canvas.drawPath(
        s.path,
        Paint()
          ..color = Colors.black.withValues(alpha: opacity)
          ..style = PaintingStyle.fill,
      );
      canvas.restore();
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final colors = [
      Colors.red,
      Colors.green,
      Colors.blue,
      Colors.orange,
      Colors.purple,
    ];

    // Centre vertically.
    canvas.translate(0, 150);

    // Calculate total width to align correctly.
    final totalWidth = data.result.totalXAdvance;

    // Center the text horizontally in the canvas.
    final startX = (size.width - totalWidth) / 2;
    canvas.translate(startX, 0);

    // No extra scaling needed because we passed fontSize to font.shape(),
    // so coordinates are already in pixels.
    const scale = 1.0;
    canvas.scale(scale);

    final count = data.result.glyphs.length;
    var currentX = 0.0;
    for (var i = 0; i < count; i++) {
      final g = data.result.glyphs[i];
      final path = data.paths[i];
      final color = colors[i % colors.length];
      final anim = _animFor(i, count, size);

      canvas.save();

      // We've ensured in the library that glyphs are always in visual LTR order.
      // So we just place and advance, then apply the animation offset.
      final floatX = currentX + g.xOffset + anim.dx;
      final floatY = g.yOffset + anim.dy;

      canvas.translate(floatX, floatY);

      // Glass break: draw the pre-cut shards instead of the whole outline.
      if (preset == _AnimationPreset.glassBreak && i < data.shards.length) {
        _paintShards(canvas, data.shards[i], color);
        canvas.restore();
        currentX += g.xAdvance;
        continue;
      }

      // Rotate/scale around the glyph's own centre so the effect looks natural.
      if (anim.rotation != 0 || anim.scale != 1) {
        final pivot = path.getBounds().center;
        canvas.translate(pivot.dx, pivot.dy);
        canvas.rotate(anim.rotation);
        canvas.scale(anim.scale);
        canvas.translate(-pivot.dx, -pivot.dy);
      }

      // Draw shadow
      final shadowPaint = Paint()
        ..color = color.withValues(alpha: 0.5 * anim.opacity)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma);

      canvas.save();
      const shadowOffsetX = 5.0;
      const shadowOffsetY = 5.0;
      canvas.translate(shadowOffsetX, shadowOffsetY);
      canvas.drawPath(path, shadowPaint);
      canvas.restore();

      // Draw glyph
      final glyphPaint = Paint()
        ..color = Colors.black.withValues(alpha: anim.opacity)
        ..style = PaintingStyle.fill;

      canvas.drawPath(path, glyphPaint);

      canvas.restore();

      currentX += g.xAdvance;
    }
  }

  @override
  bool shouldRepaint(_ShadowTextPainter oldDelegate) =>
      oldDelegate.animationValue != animationValue ||
      oldDelegate.blurSigma != blurSigma ||
      oldDelegate.preset != preset ||
      oldDelegate.data != data;
}
