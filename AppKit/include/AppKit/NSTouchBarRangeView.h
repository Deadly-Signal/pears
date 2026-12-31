// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
#import <AppKit/NSEdgeInsets.h>
@class NSColor;
@interface NSTouchBarRangeView : NSView {
    NSColor *_tintColor; unsigned long long _handleMask;
}
@property (retain) NSColor *tintColor;
@property unsigned long long handleMask;
+ (NSSize)monoHandleSize;
- (NSEdgeInsets)alignmentRectInsets;
- (NSSize)fittedSizeForSize:(NSSize)size;
- (unsigned long long)handleAtPoint:(NSPoint)point;
@end
