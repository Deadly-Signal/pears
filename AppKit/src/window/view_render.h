// SPDX-License-Identifier: MIT
#pragma once
#import <CoreGraphics/CGContext.h>
@class NSView;

// Draw a stable snapshot of the view tree into the borrowed bitmap context.
int pears_render_view_tree(NSView *root, CGContextRef context);
