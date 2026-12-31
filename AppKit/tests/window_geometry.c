// SPDX-License-Identifier: MIT
#include "../src/window/window_geometry.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>

int main(void)
{
    PearsWindowRect server;
    PearsWindowPoint point;
    assert(pears_window_rect_to_server((PearsWindowRect){40, 100, 320, 180},
                                       1080, &server) == 0);
    assert(server.x == 40 && server.y == 800 &&
           server.width == 320 && server.height == 180);
    assert(pears_window_rect_to_server((PearsWindowRect){0, -20, 50, 50},
                                       1080, &server) == 0 && server.y == 1050);
    assert(pears_window_rect_to_server((PearsWindowRect){0.5, 0, 50, 50},
                                       1080, &server) != 0);
    assert(pears_window_rect_to_server((PearsWindowRect){0, 0, -1, 50},
                                       1080, &server) != 0);
    assert(pears_window_rect_to_server((PearsWindowRect){0, 0, 50, 50},
                                       0, &server) != 0);
    assert(pears_window_rect_to_server_in_desktop(
        (PearsWindowRect){-1920, 100, 320, 180},
        (PearsWindowRect){-1920, -300, 3840, 1380}, &server) == 0);
    assert(server.x == 0 && server.y == 800 &&
           server.width == 320 && server.height == 180);
    assert(pears_window_rect_to_server_in_desktop(
        (PearsWindowRect){0, 0, 50, 50},
        (PearsWindowRect){0, 0, NAN, 1080}, &server) != 0);
    PearsWindowRect frame = {160, 140, 360, 220};
    assert(pears_window_point_to_screen(frame, (PearsWindowPoint){3, 4}, &point) == 0);
    assert(point.x == 163 && point.y == 144);
    assert(pears_window_point_from_screen(frame, point, &point) == 0);
    assert(point.x == 3 && point.y == 4);
    PearsWindowRect rect;
    assert(pears_window_rect_to_screen(frame, (PearsWindowRect){5, 6, 7, 8}, &rect) == 0);
    assert(rect.x == 165 && rect.y == 146 && rect.width == 7 && rect.height == 8);
    assert(pears_window_rect_from_screen(frame, rect, &rect) == 0);
    assert(rect.x == 5 && rect.y == 6 && rect.width == 7 && rect.height == 8);
    assert(pears_window_point_to_screen(frame,
        (PearsWindowPoint){INFINITY, 0}, &point) != 0);
    puts("window geometry: PASS server, screen conversion, roundtrip and validation");
    return 0;
}
