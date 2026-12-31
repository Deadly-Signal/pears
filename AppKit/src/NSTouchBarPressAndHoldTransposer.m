// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarPressAndHoldTransposer.h>
#import <AppKit/NSTouch.h>
#import <objc/runtime.h>

@implementation NSTouchBarPressAndHoldTransposer
- (instancetype)initWithSourceFrame:(NSRect)sourceFrame destinationContentView:(id)view frame:(NSRect)destinationFrame {
    (void)view; (void)destinationFrame;
    if ((self = [super init])) _initialXLocation = NSMidX(sourceFrame);
    return self;
}
- (double)initialXLocation { return _initialXLocation; }
- (double)minimumRequiredDistance { return 8.0; }
- (id<NSTouchBarPressAndHoldTransposerDelegate>)delegate { return _delegate; }
- (void)setDelegate:(id<NSTouchBarPressAndHoldTransposerDelegate>)value { _delegate = value; }
- (void)beginTransposingWithTouch:(id)touch {
    if (_transposingTouches) return;
    _trackingTouchID = [touch respondsToSelector:@selector(identity)] ? [touch identity] : touch;
    _transposingTouches = 1;
    if ([_delegate respondsToSelector:@selector(touchBarTransposerDidBeginTransposing:)])
        [_delegate touchBarTransposerDidBeginTransposing:self];
}
- (void)transposeTouch:(id)touch {
    if (!_transposingTouches || touch == nil) return;
    id identity = [touch respondsToSelector:@selector(identity)] ? [touch identity] : touch;
    if (_trackingTouchID != identity && ![_trackingTouchID isEqual:identity]) return;
    if ([touch respondsToSelector:@selector(phase)] &&
        [touch phase] == NSTouchPhaseCancelled) {
        [self touchCancelled:touch withEvent:nil];
    } else if ([touch respondsToSelector:@selector(phase)] &&
               [touch phase] == NSTouchPhaseEnded) {
        (void)[self touchEnded:touch withEvent:nil];
    }
}
- (signed char)transposeEvent:(id)event {
    if (event == nil) return NO;
    if (!_transposingTouches) { [self beginTransposingWithTouch:event]; return YES; }
    [self transposeTouch:event];
    return YES;
}
- (signed char)touchEnded:(id)touch withEvent:(id)event {
    (void)event;
    if (!_transposingTouches) return NO;
    id identity = [touch respondsToSelector:@selector(identity)] ? [touch identity] : touch;
    if (touch != nil && _trackingTouchID != identity && ![_trackingTouchID isEqual:identity]) return NO;
    _transposingTouches = 0; _trackingTouchID = nil;
    if ([_delegate respondsToSelector:@selector(touchBarTransposerDidEndTransposing:)])
        [_delegate touchBarTransposerDidEndTransposing:self];
    return YES;
}
- (void)touchCancelled:(id)touch withEvent:(id)event { (void)[self touchEnded:touch withEvent:event]; }
@end
