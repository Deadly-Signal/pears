// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSWindow.h>
#import <CoreGraphics/CGContext.h>

int pears_draw_window_chrome(NSWindow *window, CGContextRef context,
                             double width, double height,
                             int hovered_button, int pressed_button);
int pears_window_chrome_button_at_point(NSWindow *window, NSPoint point);
double pears_window_chrome_titlebar_height(NSWindow *window, double height);
NSRect pears_window_chrome_button_frame(NSWindow *window, int button);
