// SPDX-License-Identifier: MIT
#include "window_geometry.h"
#include <limits.h>
#include <math.h>

static int integral_in_range(double value)
{
    return isfinite(value) && value >= INT_MIN && value <= INT_MAX &&
           trunc(value) == value;
}

int pears_window_rect_to_server(PearsWindowRect cocoa, double screen_height,
                                PearsWindowRect *server)
{
    if (!server || !isfinite(screen_height) || screen_height <= 0 ||
        !integral_in_range(cocoa.x) || !integral_in_range(cocoa.y) ||
        !integral_in_range(cocoa.width) || !integral_in_range(cocoa.height) ||
        cocoa.width <= 0 || cocoa.height <= 0)
        return -1;
    double server_y = screen_height - cocoa.y - cocoa.height;
    if (!integral_in_range(server_y))
        return -1;
    *server = (PearsWindowRect){cocoa.x, server_y, cocoa.width, cocoa.height};
    return 0;
}
