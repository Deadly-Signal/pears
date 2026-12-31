// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSTouchBarPressAndHoldTransposer.h>
@class NSView;
@interface NSTouchBarStandardPopoverTransposer : NSTouchBarPressAndHoldTransposer {
    NSRect _srcFrame, _dstFrame; NSView *_contentView, *_hitView;
    long long _oldHitViewInsetMitigation, _oldHitViewRestingMitigation;
}
- (NSPoint)tranposePoint:(NSPoint)point;
- (id)transposedTouchFromTouch:(id)touch toLocation:(NSPoint)location
                  prevLocation:(NSPoint)previous phase:(NSUInteger)phase view:(id)view;
@end
