// Hand-written dart:ffi bindings for the subset of the HarfBuzz C API needed to
// shape text. The full HarfBuzz API is large; this binds only the core
// blob/face/font/buffer/shape entry points. If you install LLVM you can
// regenerate complete bindings with `dart run ffigen` using the bundled
// `ffigen.yaml`.
//
// All hb_* symbols live in `libflutter_harfbuzz.so` because HarfBuzz is
// compiled directly into that library (see ../../src/CMakeLists.txt).
//
// ignore_for_file: non_constant_identifier_names, camel_case_types
import 'dart:ffi' as ffi;

// ---------------------------------------------------------------------------
// Opaque HarfBuzz object types (always referenced through a pointer).
// ---------------------------------------------------------------------------
final class hb_blob_t extends ffi.Opaque {}

final class hb_face_t extends ffi.Opaque {}

final class hb_font_t extends ffi.Opaque {}

final class hb_buffer_t extends ffi.Opaque {}

final class hb_draw_funcs_t extends ffi.Opaque {}

/// `hb_language_t` is `const struct hb_language_impl_t *`.
final class hb_language_impl_t extends ffi.Opaque {}

// ---------------------------------------------------------------------------
// Plain structs. Field layout must match HarfBuzz exactly.
// ---------------------------------------------------------------------------

/// `hb_glyph_info_t` — 20 bytes. `var1`/`var2` are private to HarfBuzz.
final class hb_glyph_info_t extends ffi.Struct {
  @ffi.Uint32()
  external int codepoint; // after shaping: the glyph index in the font

  @ffi.Uint32()
  external int mask;

  @ffi.Uint32()
  external int cluster; // index back into the input text

  @ffi.Uint32()
  external int var1;

  @ffi.Uint32()
  external int var2;
}

/// `hb_glyph_position_t` — 20 bytes. Positions are in font units scaled by the
/// font's scale. `reserved` is HarfBuzz-private (`hb_var_int_t var`).
final class hb_glyph_position_t extends ffi.Struct {
  @ffi.Int32()
  external int x_advance;

  @ffi.Int32()
  external int y_advance;

  @ffi.Int32()
  external int x_offset;

  @ffi.Int32()
  external int y_offset;

  @ffi.Uint32()
  external int reserved;
}

final class hb_font_extents_t extends ffi.Struct {
  @ffi.Int32()
  external int ascender;

  @ffi.Int32()
  external int descender;

  @ffi.Int32()
  external int line_gap;

  @ffi.Int32()
  external int reserved9;

  @ffi.Int32()
  external int reserved8;

  @ffi.Int32()
  external int reserved7;

  @ffi.Int32()
  external int reserved6;

  @ffi.Int32()
  external int reserved5;

  @ffi.Int32()
  external int reserved4;

  @ffi.Int32()
  external int reserved3;

  @ffi.Int32()
  external int reserved2;

  @ffi.Int32()
  external int reserved1;
}

/// `hb_feature_t` — an OpenType feature to enable/disable while shaping.
final class hb_feature_t extends ffi.Struct {
  @ffi.Uint32()
  external int tag;

  @ffi.Uint32()
  external int value;

  @ffi.Uint32()
  external int start;

  @ffi.Uint32()
  external int end;
}

final class hb_draw_state_t extends ffi.Struct {
  @ffi.Int32()
  external int path_open;

  @ffi.Float()
  external double path_start_x;

  @ffi.Float()
  external double path_start_y;

  @ffi.Float()
  external double current_x;

  @ffi.Float()
  external double current_y;

  @ffi.Uint32()
  external int reserved1;

  @ffi.Uint32()
  external int reserved2;

  @ffi.Uint32()
  external int reserved3;

  @ffi.Uint32()
  external int reserved4;

  @ffi.Uint32()
  external int reserved5;

  @ffi.Uint32()
  external int reserved6;

  @ffi.Uint32()
  external int reserved7;
}

// ---------------------------------------------------------------------------
// Memory modes for hb_blob_create.
// ---------------------------------------------------------------------------
const int hbMemoryModeDuplicate = 0;
const int hbMemoryModeReadonly = 1;
const int hbMemoryModeWritable = 2;

// ---------------------------------------------------------------------------
// Native function typedefs.
// ---------------------------------------------------------------------------
typedef _BlobCreateFromFileNative =
    ffi.Pointer<hb_blob_t> Function(ffi.Pointer<ffi.Char>);
typedef _BlobCreateNative =
    ffi.Pointer<hb_blob_t> Function(
      ffi.Pointer<ffi.Char>,
      ffi.Uint32,
      ffi.Int32,
      ffi.Pointer<ffi.Void>,
      ffi.Pointer<ffi.Void>,
    );
typedef _BlobDestroyNative = ffi.Void Function(ffi.Pointer<hb_blob_t>);

typedef _FaceCreateNative =
    ffi.Pointer<hb_face_t> Function(ffi.Pointer<hb_blob_t>, ffi.Uint32);
typedef _FaceGetUintNative = ffi.Uint32 Function(ffi.Pointer<hb_face_t>);
typedef _FaceDestroyNative = ffi.Void Function(ffi.Pointer<hb_face_t>);

typedef _FontCreateNative =
    ffi.Pointer<hb_font_t> Function(ffi.Pointer<hb_face_t>);
typedef _FontSetScaleNative =
    ffi.Void Function(ffi.Pointer<hb_font_t>, ffi.Int32, ffi.Int32);
typedef _FontSetPpemNative =
    ffi.Void Function(ffi.Pointer<hb_font_t>, ffi.Uint32, ffi.Uint32);
typedef _FontSetPtemNative = ffi.Void Function(ffi.Pointer<hb_font_t>, ffi.Float);
typedef _FontSetVariationNative =
    ffi.Void Function(ffi.Pointer<hb_font_t>, ffi.Uint32, ffi.Float);
typedef _FontDestroyNative = ffi.Void Function(ffi.Pointer<hb_font_t>);

typedef _BufferCreateNative = ffi.Pointer<hb_buffer_t> Function();
typedef _BufferAddUtf8Native =
    ffi.Void Function(
      ffi.Pointer<hb_buffer_t>,
      ffi.Pointer<ffi.Char>,
      ffi.Int32,
      ffi.Uint32,
      ffi.Int32,
    );
typedef _BufferSetDirectionNative =
    ffi.Void Function(ffi.Pointer<hb_buffer_t>, ffi.Int32);
typedef _BufferGetDirectionNative =
    ffi.Int32 Function(ffi.Pointer<hb_buffer_t>);
typedef _BufferSetScriptNative =
    ffi.Void Function(ffi.Pointer<hb_buffer_t>, ffi.Uint32);
typedef _BufferSetLanguageNative =
    ffi.Void Function(
      ffi.Pointer<hb_buffer_t>,
      ffi.Pointer<hb_language_impl_t>,
    );
typedef _BufferGuessNative = ffi.Void Function(ffi.Pointer<hb_buffer_t>);
typedef _BufferSetClusterLevelNative =
    ffi.Void Function(ffi.Pointer<hb_buffer_t>, ffi.Int32);
typedef _BufferGetLengthNative = ffi.Uint32 Function(ffi.Pointer<hb_buffer_t>);
typedef _BufferGetInfosNative =
    ffi.Pointer<hb_glyph_info_t> Function(
      ffi.Pointer<hb_buffer_t>,
      ffi.Pointer<ffi.Uint32>,
    );
typedef _BufferGetPositionsNative =
    ffi.Pointer<hb_glyph_position_t> Function(
      ffi.Pointer<hb_buffer_t>,
      ffi.Pointer<ffi.Uint32>,
    );
typedef _BufferDestroyNative = ffi.Void Function(ffi.Pointer<hb_buffer_t>);

typedef _ScriptFromStringNative =
    ffi.Uint32 Function(ffi.Pointer<ffi.Char>, ffi.Int32);
typedef _LanguageFromStringNative =
    ffi.Pointer<hb_language_impl_t> Function(ffi.Pointer<ffi.Char>, ffi.Int32);
typedef _ShapeNative =
    ffi.Void Function(
      ffi.Pointer<hb_font_t>,
      ffi.Pointer<hb_buffer_t>,
      ffi.Pointer<hb_feature_t>,
      ffi.Uint32,
    );
typedef _FeatureFromStringNative =
    ffi.Int32 Function(
      ffi.Pointer<ffi.Char>,
      ffi.Int32,
      ffi.Pointer<hb_feature_t>,
    );

typedef hb_destroy_func_t = ffi.Void Function(ffi.Pointer<ffi.Void>);

typedef hb_draw_move_to_func_t =
    ffi.Void Function(
      ffi.Pointer<hb_draw_funcs_t>,
      ffi.Pointer<ffi.Void>,
      ffi.Pointer<hb_draw_state_t>,
      ffi.Float,
      ffi.Float,
      ffi.Pointer<ffi.Void>,
    );

typedef hb_draw_line_to_func_t =
    ffi.Void Function(
      ffi.Pointer<hb_draw_funcs_t>,
      ffi.Pointer<ffi.Void>,
      ffi.Pointer<hb_draw_state_t>,
      ffi.Float,
      ffi.Float,
      ffi.Pointer<ffi.Void>,
    );

typedef hb_draw_quadratic_to_func_t =
    ffi.Void Function(
      ffi.Pointer<hb_draw_funcs_t>,
      ffi.Pointer<ffi.Void>,
      ffi.Pointer<hb_draw_state_t>,
      ffi.Float,
      ffi.Float,
      ffi.Float,
      ffi.Float,
      ffi.Pointer<ffi.Void>,
    );

typedef hb_draw_cubic_to_func_t =
    ffi.Void Function(
      ffi.Pointer<hb_draw_funcs_t>,
      ffi.Pointer<ffi.Void>,
      ffi.Pointer<hb_draw_state_t>,
      ffi.Float,
      ffi.Float,
      ffi.Float,
      ffi.Float,
      ffi.Float,
      ffi.Float,
      ffi.Pointer<ffi.Void>,
    );

typedef hb_draw_close_path_func_t =
    ffi.Void Function(
      ffi.Pointer<hb_draw_funcs_t>,
      ffi.Pointer<ffi.Void>,
      ffi.Pointer<hb_draw_state_t>,
      ffi.Pointer<ffi.Void>,
    );

typedef _DrawFuncsCreateNative = ffi.Pointer<hb_draw_funcs_t> Function();
typedef _DrawFuncsDestroyNative = ffi.Void Function(ffi.Pointer<hb_draw_funcs_t>);

typedef _DrawFuncsSetMoveToNative =
    ffi.Void Function(
      ffi.Pointer<hb_draw_funcs_t>,
      ffi.Pointer<ffi.NativeFunction<hb_draw_move_to_func_t>>,
      ffi.Pointer<ffi.Void>,
      ffi.Pointer<ffi.NativeFunction<hb_destroy_func_t>>,
    );

typedef _DrawFuncsSetLineToNative =
    ffi.Void Function(
      ffi.Pointer<hb_draw_funcs_t>,
      ffi.Pointer<ffi.NativeFunction<hb_draw_line_to_func_t>>,
      ffi.Pointer<ffi.Void>,
      ffi.Pointer<ffi.NativeFunction<hb_destroy_func_t>>,
    );

typedef _DrawFuncsSetQuadraticToNative =
    ffi.Void Function(
      ffi.Pointer<hb_draw_funcs_t>,
      ffi.Pointer<ffi.NativeFunction<hb_draw_quadratic_to_func_t>>,
      ffi.Pointer<ffi.Void>,
      ffi.Pointer<ffi.NativeFunction<hb_destroy_func_t>>,
    );

typedef _DrawFuncsSetCubicToNative =
    ffi.Void Function(
      ffi.Pointer<hb_draw_funcs_t>,
      ffi.Pointer<ffi.NativeFunction<hb_draw_cubic_to_func_t>>,
      ffi.Pointer<ffi.Void>,
      ffi.Pointer<ffi.NativeFunction<hb_destroy_func_t>>,
    );

typedef _DrawFuncsSetClosePathNative =
    ffi.Void Function(
      ffi.Pointer<hb_draw_funcs_t>,
      ffi.Pointer<ffi.NativeFunction<hb_draw_close_path_func_t>>,
      ffi.Pointer<ffi.Void>,
      ffi.Pointer<ffi.NativeFunction<hb_destroy_func_t>>,
    );

typedef _FontDrawGlyphNative =
    ffi.Void Function(
      ffi.Pointer<hb_font_t>,
      ffi.Uint32,
      ffi.Pointer<hb_draw_funcs_t>,
      ffi.Pointer<ffi.Void>,
    );

typedef _VersionStringNative = ffi.Pointer<ffi.Char> Function();

typedef _FontGetHExtentsNative =
    ffi.Int32 Function(ffi.Pointer<hb_font_t>, ffi.Pointer<hb_font_extents_t>);

/// Looks up and exposes the HarfBuzz functions in [lib].
class HarfBuzzBindings {
  HarfBuzzBindings(ffi.DynamicLibrary lib)
    : blobCreateFromFile = lib
          .lookupFunction<
            _BlobCreateFromFileNative,
            ffi.Pointer<hb_blob_t> Function(ffi.Pointer<ffi.Char>)
          >('hb_blob_create_from_file_or_fail'),
      blobCreate = lib
          .lookupFunction<
            _BlobCreateNative,
            ffi.Pointer<hb_blob_t> Function(
              ffi.Pointer<ffi.Char>,
              int,
              int,
              ffi.Pointer<ffi.Void>,
              ffi.Pointer<ffi.Void>,
            )
          >('hb_blob_create'),
      blobDestroy = lib
          .lookupFunction<
            _BlobDestroyNative,
            void Function(ffi.Pointer<hb_blob_t>)
          >('hb_blob_destroy'),
      faceCreate = lib
          .lookupFunction<
            _FaceCreateNative,
            ffi.Pointer<hb_face_t> Function(ffi.Pointer<hb_blob_t>, int)
          >('hb_face_create'),
      faceGetUpem = lib
          .lookupFunction<
            _FaceGetUintNative,
            int Function(ffi.Pointer<hb_face_t>)
          >('hb_face_get_upem'),
      faceGetGlyphCount = lib
          .lookupFunction<
            _FaceGetUintNative,
            int Function(ffi.Pointer<hb_face_t>)
          >('hb_face_get_glyph_count'),
      faceDestroy = lib
          .lookupFunction<
            _FaceDestroyNative,
            void Function(ffi.Pointer<hb_face_t>)
          >('hb_face_destroy'),
      fontCreate = lib
          .lookupFunction<
            _FontCreateNative,
            ffi.Pointer<hb_font_t> Function(ffi.Pointer<hb_face_t>)
          >('hb_font_create'),
      fontSetScale = lib
          .lookupFunction<
            _FontSetScaleNative,
            void Function(ffi.Pointer<hb_font_t>, int, int)
          >('hb_font_set_scale'),
      fontSetPpem = lib
          .lookupFunction<
            _FontSetPpemNative,
            void Function(ffi.Pointer<hb_font_t>, int, int)
          >('hb_font_set_ppem'),
      fontSetPtem = lib
          .lookupFunction<
            _FontSetPtemNative,
            void Function(ffi.Pointer<hb_font_t>, double)
          >('hb_font_set_ptem'),
      fontSetVariation = lib
          .lookupFunction<
            _FontSetVariationNative,
            void Function(ffi.Pointer<hb_font_t>, int, double)
          >('hb_font_set_variation'),
      fontGetHExtents = lib
          .lookupFunction<
            _FontGetHExtentsNative,
            int Function(ffi.Pointer<hb_font_t>, ffi.Pointer<hb_font_extents_t>)
          >('hb_font_get_h_extents'),
      fontDestroy = lib
          .lookupFunction<
            _FontDestroyNative,
            void Function(ffi.Pointer<hb_font_t>)
          >('hb_font_destroy'),
      bufferCreate = lib
          .lookupFunction<
            _BufferCreateNative,
            ffi.Pointer<hb_buffer_t> Function()
          >('hb_buffer_create'),
      bufferAddUtf8 = lib
          .lookupFunction<
            _BufferAddUtf8Native,
            void Function(
              ffi.Pointer<hb_buffer_t>,
              ffi.Pointer<ffi.Char>,
              int,
              int,
              int,
            )
          >('hb_buffer_add_utf8'),
      bufferSetDirection = lib
          .lookupFunction<
            _BufferSetDirectionNative,
            void Function(ffi.Pointer<hb_buffer_t>, int)
          >('hb_buffer_set_direction'),
      bufferGetDirection = lib
          .lookupFunction<
            _BufferGetDirectionNative,
            int Function(ffi.Pointer<hb_buffer_t>)
          >('hb_buffer_get_direction'),
      bufferSetScript = lib
          .lookupFunction<
            _BufferSetScriptNative,
            void Function(ffi.Pointer<hb_buffer_t>, int)
          >('hb_buffer_set_script'),
      bufferSetLanguage = lib
          .lookupFunction<
            _BufferSetLanguageNative,
            void Function(
              ffi.Pointer<hb_buffer_t>,
              ffi.Pointer<hb_language_impl_t>,
            )
          >('hb_buffer_set_language'),
      bufferGuessSegmentProperties = lib
          .lookupFunction<
            _BufferGuessNative,
            void Function(ffi.Pointer<hb_buffer_t>)
          >('hb_buffer_guess_segment_properties'),
      bufferSetClusterLevel = lib
          .lookupFunction<
            _BufferSetClusterLevelNative,
            void Function(ffi.Pointer<hb_buffer_t>, int)
          >('hb_buffer_set_cluster_level'),
      bufferGetLength = lib
          .lookupFunction<
            _BufferGetLengthNative,
            int Function(ffi.Pointer<hb_buffer_t>)
          >('hb_buffer_get_length'),
      bufferGetGlyphInfos = lib
          .lookupFunction<
            _BufferGetInfosNative,
            ffi.Pointer<hb_glyph_info_t> Function(
              ffi.Pointer<hb_buffer_t>,
              ffi.Pointer<ffi.Uint32>,
            )
          >('hb_buffer_get_glyph_infos'),
      bufferGetGlyphPositions = lib
          .lookupFunction<
            _BufferGetPositionsNative,
            ffi.Pointer<hb_glyph_position_t> Function(
              ffi.Pointer<hb_buffer_t>,
              ffi.Pointer<ffi.Uint32>,
            )
          >('hb_buffer_get_glyph_positions'),
      bufferDestroy = lib
          .lookupFunction<
            _BufferDestroyNative,
            void Function(ffi.Pointer<hb_buffer_t>)
          >('hb_buffer_destroy'),
      scriptFromString = lib
          .lookupFunction<
            _ScriptFromStringNative,
            int Function(ffi.Pointer<ffi.Char>, int)
          >('hb_script_from_string'),
      languageFromString = lib
          .lookupFunction<
            _LanguageFromStringNative,
            ffi.Pointer<hb_language_impl_t> Function(ffi.Pointer<ffi.Char>, int)
          >('hb_language_from_string'),
      shape = lib
          .lookupFunction<
            _ShapeNative,
            void Function(
              ffi.Pointer<hb_font_t>,
              ffi.Pointer<hb_buffer_t>,
              ffi.Pointer<hb_feature_t>,
              int,
            )
          >('hb_shape'),
      featureFromString = lib
          .lookupFunction<
            _FeatureFromStringNative,
            int Function(ffi.Pointer<ffi.Char>, int, ffi.Pointer<hb_feature_t>)
          >('hb_feature_from_string'),
      drawFuncsCreate = lib
          .lookupFunction<
            _DrawFuncsCreateNative,
            ffi.Pointer<hb_draw_funcs_t> Function()
          >('hb_draw_funcs_create'),
      drawFuncsDestroy = lib
          .lookupFunction<
            _DrawFuncsDestroyNative,
            void Function(ffi.Pointer<hb_draw_funcs_t>)
          >('hb_draw_funcs_destroy'),
      drawFuncsSetMoveToFunc = lib
          .lookupFunction<
            _DrawFuncsSetMoveToNative,
            void Function(
              ffi.Pointer<hb_draw_funcs_t>,
              ffi.Pointer<ffi.NativeFunction<hb_draw_move_to_func_t>>,
              ffi.Pointer<ffi.Void>,
              ffi.Pointer<ffi.NativeFunction<hb_destroy_func_t>>,
            )
          >('hb_draw_funcs_set_move_to_func'),
      drawFuncsSetLineToFunc = lib
          .lookupFunction<
            _DrawFuncsSetLineToNative,
            void Function(
              ffi.Pointer<hb_draw_funcs_t>,
              ffi.Pointer<ffi.NativeFunction<hb_draw_line_to_func_t>>,
              ffi.Pointer<ffi.Void>,
              ffi.Pointer<ffi.NativeFunction<hb_destroy_func_t>>,
            )
          >('hb_draw_funcs_set_line_to_func'),
      drawFuncsSetQuadraticToFunc = lib
          .lookupFunction<
            _DrawFuncsSetQuadraticToNative,
            void Function(
              ffi.Pointer<hb_draw_funcs_t>,
              ffi.Pointer<ffi.NativeFunction<hb_draw_quadratic_to_func_t>>,
              ffi.Pointer<ffi.Void>,
              ffi.Pointer<ffi.NativeFunction<hb_destroy_func_t>>,
            )
          >('hb_draw_funcs_set_quadratic_to_func'),
      drawFuncsSetCubicToFunc = lib
          .lookupFunction<
            _DrawFuncsSetCubicToNative,
            void Function(
              ffi.Pointer<hb_draw_funcs_t>,
              ffi.Pointer<ffi.NativeFunction<hb_draw_cubic_to_func_t>>,
              ffi.Pointer<ffi.Void>,
              ffi.Pointer<ffi.NativeFunction<hb_destroy_func_t>>,
            )
          >('hb_draw_funcs_set_cubic_to_func'),
      drawFuncsSetClosePathFunc = lib
          .lookupFunction<
            _DrawFuncsSetClosePathNative,
            void Function(
              ffi.Pointer<hb_draw_funcs_t>,
              ffi.Pointer<ffi.NativeFunction<hb_draw_close_path_func_t>>,
              ffi.Pointer<ffi.Void>,
              ffi.Pointer<ffi.NativeFunction<hb_destroy_func_t>>,
            )
          >('hb_draw_funcs_set_close_path_func'),
      fontDrawGlyph = lib
          .lookupFunction<
            _FontDrawGlyphNative,
            void Function(
              ffi.Pointer<hb_font_t>,
              int,
              ffi.Pointer<hb_draw_funcs_t>,
              ffi.Pointer<ffi.Void>,
            )
          >('hb_font_draw_glyph'),
      versionString = lib
          .lookupFunction<
            _VersionStringNative,
            ffi.Pointer<ffi.Char> Function()
          >('hb_version_string');

  final ffi.Pointer<hb_blob_t> Function(ffi.Pointer<ffi.Char>)
  blobCreateFromFile;
  final ffi.Pointer<hb_blob_t> Function(
    ffi.Pointer<ffi.Char>,
    int,
    int,
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.Void>,
  )
  blobCreate;
  final void Function(ffi.Pointer<hb_blob_t>) blobDestroy;

  final ffi.Pointer<hb_face_t> Function(ffi.Pointer<hb_blob_t>, int) faceCreate;
  final int Function(ffi.Pointer<hb_face_t>) faceGetUpem;
  final int Function(ffi.Pointer<hb_face_t>) faceGetGlyphCount;
  final void Function(ffi.Pointer<hb_face_t>) faceDestroy;

  final ffi.Pointer<hb_font_t> Function(ffi.Pointer<hb_face_t>) fontCreate;
  final void Function(ffi.Pointer<hb_font_t>, int, int) fontSetScale;
  final void Function(ffi.Pointer<hb_font_t>, int, int) fontSetPpem;
  final void Function(ffi.Pointer<hb_font_t>, double) fontSetPtem;
  final void Function(ffi.Pointer<hb_font_t>, int, double) fontSetVariation;
  final int Function(ffi.Pointer<hb_font_t>, ffi.Pointer<hb_font_extents_t>)
  fontGetHExtents;
  final void Function(ffi.Pointer<hb_font_t>) fontDestroy;

  final ffi.Pointer<hb_buffer_t> Function() bufferCreate;
  final void Function(
    ffi.Pointer<hb_buffer_t>,
    ffi.Pointer<ffi.Char>,
    int,
    int,
    int,
  )
  bufferAddUtf8;
  final void Function(ffi.Pointer<hb_buffer_t>, int) bufferSetDirection;
  final int Function(ffi.Pointer<hb_buffer_t>) bufferGetDirection;
  final void Function(ffi.Pointer<hb_buffer_t>, int) bufferSetScript;
  final void Function(ffi.Pointer<hb_buffer_t>, ffi.Pointer<hb_language_impl_t>)
  bufferSetLanguage;
  final void Function(ffi.Pointer<hb_buffer_t>) bufferGuessSegmentProperties;
  final void Function(ffi.Pointer<hb_buffer_t>, int) bufferSetClusterLevel;
  final int Function(ffi.Pointer<hb_buffer_t>) bufferGetLength;
  final ffi.Pointer<hb_glyph_info_t> Function(
    ffi.Pointer<hb_buffer_t>,
    ffi.Pointer<ffi.Uint32>,
  )
  bufferGetGlyphInfos;
  final ffi.Pointer<hb_glyph_position_t> Function(
    ffi.Pointer<hb_buffer_t>,
    ffi.Pointer<ffi.Uint32>,
  )
  bufferGetGlyphPositions;
  final void Function(ffi.Pointer<hb_buffer_t>) bufferDestroy;

  final int Function(ffi.Pointer<ffi.Char>, int) scriptFromString;
  final ffi.Pointer<hb_language_impl_t> Function(ffi.Pointer<ffi.Char>, int)
  languageFromString;
  final void Function(
    ffi.Pointer<hb_font_t>,
    ffi.Pointer<hb_buffer_t>,
    ffi.Pointer<hb_feature_t>,
    int,
  )
  shape;
  final int Function(ffi.Pointer<ffi.Char>, int, ffi.Pointer<hb_feature_t>)
  featureFromString;

  final ffi.Pointer<hb_draw_funcs_t> Function() drawFuncsCreate;
  final void Function(ffi.Pointer<hb_draw_funcs_t>) drawFuncsDestroy;
  final void Function(
    ffi.Pointer<hb_draw_funcs_t>,
    ffi.Pointer<ffi.NativeFunction<hb_draw_move_to_func_t>>,
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.NativeFunction<hb_destroy_func_t>>,
  )
  drawFuncsSetMoveToFunc;
  final void Function(
    ffi.Pointer<hb_draw_funcs_t>,
    ffi.Pointer<ffi.NativeFunction<hb_draw_line_to_func_t>>,
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.NativeFunction<hb_destroy_func_t>>,
  )
  drawFuncsSetLineToFunc;
  final void Function(
    ffi.Pointer<hb_draw_funcs_t>,
    ffi.Pointer<ffi.NativeFunction<hb_draw_quadratic_to_func_t>>,
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.NativeFunction<hb_destroy_func_t>>,
  )
  drawFuncsSetQuadraticToFunc;
  final void Function(
    ffi.Pointer<hb_draw_funcs_t>,
    ffi.Pointer<ffi.NativeFunction<hb_draw_cubic_to_func_t>>,
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.NativeFunction<hb_destroy_func_t>>,
  )
  drawFuncsSetCubicToFunc;
  final void Function(
    ffi.Pointer<hb_draw_funcs_t>,
    ffi.Pointer<ffi.NativeFunction<hb_draw_close_path_func_t>>,
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.NativeFunction<hb_destroy_func_t>>,
  )
  drawFuncsSetClosePathFunc;
  final void Function(
    ffi.Pointer<hb_font_t>,
    int,
    ffi.Pointer<hb_draw_funcs_t>,
    ffi.Pointer<ffi.Void>,
  )
  fontDrawGlyph;

  final ffi.Pointer<ffi.Char> Function() versionString;
}
