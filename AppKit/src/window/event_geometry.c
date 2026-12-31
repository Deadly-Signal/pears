// SPDX-License-Identifier: MIT
#include "event_geometry.h"

double pears_event_window_y(double window_height, double server_y)
{
    return window_height - server_y;
}
