// SPDX-License-Identifier: MIT
#pragma once
#include "window_backend.h"

// Tahoe window rectangles use a bottom-left origin; pearOS server frames use
// a top-left origin. Decorations are absent in this initial style-zero slice.
int pears_window_rect_to_server(PearsWindowRect cocoa, double screen_height,
                                PearsWindowRect *server);
