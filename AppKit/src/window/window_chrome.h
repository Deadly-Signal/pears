// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSWindow.h>
#import <CoreGraphics/CGContext.h>

int pears_draw_window_chrome(NSWindow *window, CGContextRef context,
                             double width, double height);
int pears_window_chrome_button_at_point(NSWindow *window, NSPoint point);
