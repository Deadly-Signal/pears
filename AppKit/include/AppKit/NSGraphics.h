// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSGeometry.h>
#import <CoreGraphics/CGImage.h>

typedef NSUInteger NSCompositingOperation;
enum {
    NSCompositeClear = 0,
    NSCompositeCopy = 1,
    NSCompositeSourceOver = 2,
    NSCompositeSourceIn = 3,
    NSCompositeSourceOut = 4,
    NSCompositeSourceAtop = 5,
    NSCompositeDestinationOver = 6,
    NSCompositeDestinationIn = 7,
    NSCompositeDestinationOut = 8,
    NSCompositeDestinationAtop = 9,
    NSCompositeXOR = 10,
    NSCompositePlusDarker = 11,
    NSCompositePlusLighter = 12,
};

FOUNDATION_EXPORT void NSRectFillUsingOperation(NSRect rect,
                                                NSCompositingOperation operation);
FOUNDATION_EXPORT void NSBeep(void);
FOUNDATION_EXPORT void NSRectFill(NSRect rect);
FOUNDATION_EXPORT void NSFrameRect(NSRect rect);
FOUNDATION_EXPORT void NSFrameRectWithWidth(NSRect rect, CGFloat width);
FOUNDATION_EXPORT void NSRectFillList(const NSRect *rects, NSInteger count);
FOUNDATION_EXPORT void NSDrawFocusRing(NSRect rect);
FOUNDATION_EXPORT void NSDrawRoundedRect(NSRect rect, CGFloat radius,
                                         NSCompositingOperation operation);
FOUNDATION_EXPORT void NSRectClipRounded(NSRect rect, CGFloat radius);
FOUNDATION_EXPORT void NSFrameRoundedRect(NSRect rect, CGFloat radius,
                                          CGFloat width,
                                          NSCompositingOperation operation);
FOUNDATION_EXPORT void NSRectClip(NSRect rect);
FOUNDATION_EXPORT void NSRectClipList(const NSRect *rects, NSInteger count);
FOUNDATION_EXPORT void NSDrawImage(NSRect rect, CGImageRef image,
                                   NSCompositingOperation operation, double fraction);
FOUNDATION_EXPORT void NSDrawNinePartImage(NSRect rect, CGImageRef image,
                                           CGFloat left, CGFloat right,
                                           CGFloat top, CGFloat bottom,
                                           NSCompositingOperation operation,
                                           double fraction);
FOUNDATION_EXPORT void NSDrawFocusRingWithWidth(NSRect rect, CGFloat width,
                                                double fraction);

FOUNDATION_EXPORT NSRect NSIntersectionRect(NSRect aRect, NSRect bRect);
FOUNDATION_EXPORT NSRect NSUnionRect(NSRect aRect, NSRect bRect);
FOUNDATION_EXPORT NSRect NSStandardizeRect(NSRect aRect);
FOUNDATION_EXPORT NSRect NSInsetRect(NSRect aRect, CGFloat dX, CGFloat dY);
FOUNDATION_EXPORT NSRect NSOffsetRect(NSRect aRect, CGFloat dX, CGFloat dY);

FOUNDATION_EXPORT void NSDivideRect(NSRect inRect, NSRect *slice,
                                    NSRect *remainder, CGFloat amount,
                                    NSRectEdge edge);
