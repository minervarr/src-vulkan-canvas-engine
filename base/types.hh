#pragma once
// Small value types shared by the draw, layout and UI layers.
//
// Compatibility header: Color now lives in vce_color (color) and Rect in
// vce_geom (geom). Both are re-exported here so every existing
// `#include "types.hh"` keeps compiling unchanged.

#include "vce_color.hh"
#include "vce_geom.hh"
