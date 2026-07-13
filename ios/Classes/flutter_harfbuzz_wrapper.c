// Podspecs cannot reference source files outside their own directory, so this
// forwarder relatively includes the shared C wrapper under ../src. See the
// comment in ../flutter_harfbuzz.podspec for the full explanation.
#include "../../src/flutter_harfbuzz.c"
