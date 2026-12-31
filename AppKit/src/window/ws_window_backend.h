// SPDX-License-Identifier: MIT
#pragma once
#include "window_backend.h"
#include <ws_client.h>

// Both accessors use the same lazily opened process connection. The current
// implementation is single-threaded and intentionally keeps it until exit.
const PearsWindowBackend *pears_ws_window_backend(void);
ws_conn *pears_ws_shared_connection(void);
// Send one of the WindowServer's standard cursor shape identifiers.
int pears_ws_set_cursor_shape(int shape);
// Upload one unnamed BGRA-premultiplied cursor and apply it immediately.
// Pixel dimensions are limited to 1..0x400; logical sizes are integer points
// on the WindowServer wire and hotspot coordinates are pixel coordinates.
int pears_ws_upload_cursor_image(const uint8_t *bgra_premultiplied,
                                 unsigned width_px, unsigned height_px,
                                 double width_pts, double height_pts,
                                 double hot_spot_x, double hot_spot_y);
// Tracking rectangles use window-local, top-left integer coordinates. IDs are
// the 32-bit tags echoed by the WindowServer's enter/exit event protocol.
int pears_ws_tracking_set(uint32_t window, uint64_t identifier,
                          PearsWindowRect rect);
int pears_ws_tracking_remove(uint32_t window, uint64_t identifier);
