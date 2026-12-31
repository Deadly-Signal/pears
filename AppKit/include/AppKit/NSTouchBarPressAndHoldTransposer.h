// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>
@protocol NSTouchBarPressAndHoldTransposerDelegate <NSObject>
@optional
- (void)touchBarTransposerDidBeginTransposing:(id)transposer;
- (void)touchBarTransposerDidEndTransposing:(id)transposer;
@end
@interface NSTouchBarPressAndHoldTransposer : NSObject {
    double _initialXLocation;
    __weak id<NSTouchBarPressAndHoldTransposerDelegate> _delegate;
    id _trackingTouchID; signed char _transposingTouches;
}
@property (readonly) double initialXLocation;
@property (readonly) double minimumRequiredDistance;
@property (weak) id<NSTouchBarPressAndHoldTransposerDelegate> delegate;
- (instancetype)initWithSourceFrame:(NSRect)sourceFrame destinationContentView:(id)view frame:(NSRect)destinationFrame;
- (signed char)transposeEvent:(id)event;
- (void)beginTransposingWithTouch:(id)touch;
- (void)transposeTouch:(id)touch;
- (signed char)touchEnded:(id)touch withEvent:(id)event;
- (void)touchCancelled:(id)touch withEvent:(id)event;
@end
