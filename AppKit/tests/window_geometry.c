// SPDX-License-Identifier: MIT
#include "../src/window/window_geometry.h"
#include <assert.h>
#include <stdio.h>

int main(void)
{
    PearsWindowRect server;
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
    puts("window geometry: PASS Cocoa/server origin mapping and validation");
    return 0;
}
