// SPDX-License-Identifier: MIT
#import <AppKit/NSAlignmentFeedbackFilter.h>
#import <AppKit/NSHapticFeedbackManager.h>
#import <Foundation/NSNumber.h>
#import <math.h>

@interface _NSAlignmentFeedbackTokenImpl : NSObject <NSAlignmentFeedbackToken> {
@public
    NSPoint _previousPoint;
    NSPoint _alignedPoint;
    NSPoint _defaultPoint;
    __weak NSView *_view;
}
- (instancetype)initWithView:(NSView *)view previous:(NSPoint)previous
                     aligned:(NSPoint)aligned defaultPoint:(NSPoint)defaultPoint;
@end

@implementation _NSAlignmentFeedbackTokenImpl
- (instancetype)initWithView:(NSView *)view previous:(NSPoint)previous
                     aligned:(NSPoint)aligned defaultPoint:(NSPoint)defaultPoint
{
    self = [super init];
    if (self) {
        _view = view;
        _previousPoint = previous;
        _alignedPoint = aligned;
        _defaultPoint = defaultPoint;
    }
    return self;
}
@end

@implementation NSAlignmentFeedbackFilter
// TODO: Add event tracking and real alignment/haptic coalescing when the input
// event and haptic backends are available.
+ (unsigned long long)inputEventMask { return 0; }
- (id)_actuationBlock { return nil; }
- (id)_alignmentFeedbackFilterImpl { return nil; }
- (void)_setActuationBlock:(id)block coalesce:(signed char)coalesce
{
    (void)block;
    (void)coalesce;
}
- (void)_setSnapDistance:(double)distance { (void)distance; }
- (void)_updateDragOnLocation:(NSPoint)location timestamp:(double)timestamp
                modifierFlags:(unsigned long long)flags recognizer:(id)recognizer
{
    (void)location;
    (void)timestamp;
    (void)flags;
    (void)recognizer;
}
- (id<NSAlignmentFeedbackToken>)alignmentFeedbackTokenForHorizontalMovementInView:(NSView *)view
                                                                          previousX:(double)previousX
                                                                            alignedX:(double)alignedX
                                                                             defaultX:(double)defaultX
{
    return [self alignmentFeedbackTokenForMovementInView:view
        previousPoint:NSMakePoint(previousX, 0.0) alignedPoint:NSMakePoint(alignedX, 0.0)
        defaultPoint:NSMakePoint(defaultX, 0.0)];
}
- (id<NSAlignmentFeedbackToken>)alignmentFeedbackTokenForMovementInView:(NSView *)view
                                                          previousPoint:(NSPoint)previousPoint
                                                            alignedPoint:(NSPoint)alignedPoint
                                                             defaultPoint:(NSPoint)defaultPoint
{
    if (!isfinite(previousPoint.x) || !isfinite(previousPoint.y)
        || !isfinite(alignedPoint.x) || !isfinite(alignedPoint.y)
        || !isfinite(defaultPoint.x) || !isfinite(defaultPoint.y))
        return nil;
    return [[_NSAlignmentFeedbackTokenImpl alloc] initWithView:view
        previous:previousPoint aligned:alignedPoint defaultPoint:defaultPoint];
}
- (id<NSAlignmentFeedbackToken>)alignmentFeedbackTokenForVerticalMovementInView:(NSView *)view
                                                                        previousY:(double)previousY
                                                                          alignedY:(double)alignedY
                                                                           defaultY:(double)defaultY
{
    return [self alignmentFeedbackTokenForMovementInView:view
        previousPoint:NSMakePoint(0.0, previousY) alignedPoint:NSMakePoint(0.0, alignedY)
        defaultPoint:NSMakePoint(0.0, defaultY)];
}
- (void)performFeedback:(id<NSAlignmentFeedbackToken>)feedback
        performanceTime:(unsigned long long)performanceTime
{
    if (feedback != nil)
        [[NSHapticFeedbackManager defaultPerformer]
            performFeedbackPattern:0 performanceTime:performanceTime];
}
- (void)updateWithEvent:(id)event { (void)event; }
- (void)updateWithPanRecognizer:(id)recognizer { (void)recognizer; }
@end
