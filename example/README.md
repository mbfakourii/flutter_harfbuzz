# flutter_harfbuzz_example

Demonstrates the [`flutter_harfbuzz`](../) plugin.

The app has two screens:

1. **Shaping table** — loads the bundled Vazirmatn font and shapes four sample
   runs (Persian RTL, Arabic ligatures, Latin LTR, and an auto-detected run),
   showing the HarfBuzz version, the font's units-per-em, and a per-glyph table
   of glyph id, cluster, x-advance, and x-offset.
2. **Shadow Text Demo** (palette icon in the app bar) — renders shaped glyph
   outlines via `HarfBuzzFont.getGlyphPath` in a `CustomPainter`, with live
   controls for text, direction, font, size, weight, letter spacing, and shadow
   blur.

## Running

```sh
flutter run                 # pick a device when prompted
flutter run -d windows      # Windows desktop
flutter run -d macos        # macOS desktop
flutter run -d linux        # Linux desktop
# or run on a connected Android / iOS device
```

The first build compiles HarfBuzz from source, so it can take a bit longer than
a typical Flutter app; later builds are cached.
