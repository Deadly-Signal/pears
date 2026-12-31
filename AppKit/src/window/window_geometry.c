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

int pears_window_rect_to_server_in_desktop(PearsWindowRect cocoa,
                                           PearsWindowRect desktop,
                                           PearsWindowRect *server)
{
    if (!server || !isfinite(desktop.x) || !isfinite(desktop.y) ||
        !isfinite(desktop.width) || !isfinite(desktop.height) ||
        desktop.width <= 0 || desktop.height <= 0 ||
        !integral_in_range(cocoa.x) || !integral_in_range(cocoa.y) ||
        !integral_in_range(cocoa.width) || !integral_in_range(cocoa.height) ||
        cocoa.width <= 0 || cocoa.height <= 0)
        return -1;
    double server_x = cocoa.x - desktop.x;
    double server_y = desktop.y + desktop.height - cocoa.y - cocoa.height;
    if (!integral_in_range(server_x) || !integral_in_range(server_y))
        return -1;
    *server = (PearsWindowRect){server_x, server_y, cocoa.width, cocoa.height};
    return 0;
}

static int translate_point(PearsWindowRect frame, PearsWindowPoint point,
                           double direction, PearsWindowPoint *translated)
{
    if (!translated || !isfinite(frame.x) || !isfinite(frame.y) ||
        !isfinite(point.x) || !isfinite(point.y))
        return -1;
    PearsWindowPoint result = {
        point.x + direction * frame.x,
        point.y + direction * frame.y
    };
    if (!isfinite(result.x) || !isfinite(result.y))
        return -1;
    *translated = result;
    return 0;
}

int pears_window_point_to_screen(PearsWindowRect frame, PearsWindowPoint point,
                                 PearsWindowPoint *screen)
{
    return translate_point(frame, point, 1.0, screen);
}

int pears_window_point_from_screen(PearsWindowRect frame, PearsWindowPoint screen,
                                   PearsWindowPoint *point)
{
    return translate_point(frame, screen, -1.0, point);
}

static int translate_rect(PearsWindowRect frame, PearsWindowRect rect,
                          double direction, PearsWindowRect *translated)
{
    if (!translated || !isfinite(frame.x) || !isfinite(frame.y) ||
        !isfinite(rect.x) || !isfinite(rect.y) ||
        !isfinite(rect.width) || !isfinite(rect.height))
        return -1;
    PearsWindowRect result = rect;
    result.x += direction * frame.x;
    result.y += direction * frame.y;
    if (!isfinite(result.x) || !isfinite(result.y))
        return -1;
    *translated = result;
    return 0;
}

int pears_window_rect_to_screen(PearsWindowRect frame, PearsWindowRect rect,
                                PearsWindowRect *screen)
{
    return translate_rect(frame, rect, 1.0, screen);
}

int pears_window_rect_from_screen(PearsWindowRect frame, PearsWindowRect screen,
                                  PearsWindowRect *rect)
{
    return translate_rect(frame, screen, -1.0, rect);
}
