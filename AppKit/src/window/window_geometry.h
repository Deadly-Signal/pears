// SPDX-License-Identifier: MIT
#pragma once
#include "window_backend.h"

typedef struct { double x, y; } PearsWindowPoint;

// Tahoe window rectangles use a bottom-left origin; pearOS server frames use
// a top-left origin. Decorations are absent in this initial style-zero slice.
int pears_window_rect_to_server(PearsWindowRect cocoa, double screen_height,
                                PearsWindowRect *server);
// Convert global Cocoa coordinates to a top-left-origin server desktop whose
// bounds may begin away from (0, 0), as with displays arranged to the left or
// above the primary display.
int pears_window_rect_to_server_in_desktop(PearsWindowRect cocoa,
                                           PearsWindowRect desktop,
                                           PearsWindowRect *server);
// Convert between window-local and global Cocoa screen coordinates.
int pears_window_point_to_screen(PearsWindowRect frame, PearsWindowPoint point,
                                 PearsWindowPoint *screen);
int pears_window_point_from_screen(PearsWindowRect frame, PearsWindowPoint screen,
                                   PearsWindowPoint *point);
int pears_window_rect_to_screen(PearsWindowRect frame, PearsWindowRect rect,
                                PearsWindowRect *screen);
int pears_window_rect_from_screen(PearsWindowRect frame, PearsWindowRect screen,
                                  PearsWindowRect *rect);
