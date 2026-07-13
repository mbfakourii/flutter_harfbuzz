#include "flutter_harfbuzz.h"

#include "hb.h"

FFI_PLUGIN_EXPORT const char *flutter_harfbuzz_version(void) {
  return hb_version_string();
}
