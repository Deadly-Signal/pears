// SPDX-License-Identifier: MIT
#pragma once

// Convert top-down window-local server coordinates into Cocoa's y-up space.
double pears_event_window_y(double window_height, double server_y);
