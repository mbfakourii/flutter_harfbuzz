// Forwarder that pulls the whole HarfBuzz "amalgamation" into this translation
// unit. harfbuzz.cc #includes every core .cc file, so the entire library is
// compiled from one object. Its internal `#include`s resolve relative to the
// real harfbuzz.cc location, so no extra include paths are required here.
#include "../../src/harfbuzz/src/harfbuzz.cc"
