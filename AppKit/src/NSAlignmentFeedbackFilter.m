// SPDX-License-Identifier: MIT
#import <AppKit/NSAlignmentFeedbackFilter.h>
#import <AppKit/NSHapticFeedbackManager.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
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
static char NSAlignmentActuationBlockKey;
static char NSAlignmentSnapDistanceKey;
static char NSAlignmentDragLocationKey;
static char NSAlignmentDragTimestampKey;
static char NSAlignmentDragFlagsKey;
static char NSAlignmentDragRecognizerKey;
static char NSAlignmentCoalesceKey;

+ (unsigned long long)inputEventMask { return 0; }
- (id)_actuationBlock { return objc_getAssociatedObject(self, &NSAlignmentActuationBlockKey); }
- (id)_alignmentFeedbackFilterImpl { return nil; }
- (void)_setActuationBlock:(id)block coalesce:(signed char)coalesce
{
    objc_setAssociatedObject(self, &NSAlignmentActuationBlockKey, block,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    objc_setAssociatedObject(self, &NSAlignmentCoalesceKey,
                             [NSNumber numberWithBool:coalesce != 0],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    // TODO: Apply coalescing through the window backend's actuation timing queue.
}
- (void)_setSnapDistance:(double)distance
{
    if (!isfinite(distance) || distance < 0.0) distance = 0.0;
    objc_setAssociatedObject(self, &NSAlignmentSnapDistanceKey,
                             [NSNumber numberWithDouble:distance],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)_updateDragOnLocation:(NSPoint)location timestamp:(double)timestamp
                 modifierFlags:(unsigned long long)flags recognizer:(id)recognizer
{
    if (!isfinite(location.x) || !isfinite(location.y) || !isfinite(timestamp)) return;
    objc_setAssociatedObject(self, &NSAlignmentDragLocationKey,
                             [NSValue valueWithPoint:location],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &NSAlignmentDragTimestampKey,
                             [NSNumber numberWithDouble:timestamp],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &NSAlignmentDragFlagsKey,
                             [NSNumber numberWithUnsignedLongLong:flags],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &NSAlignmentDragRecognizerKey, recognizer,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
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
- (void)updateWithEvent:(id)event
{
    if (![event isKindOfClass:[NSEvent class]]) return;
    NSEvent *inputEvent = event;
    [self _updateDragOnLocation:inputEvent.locationInWindow
                     timestamp:inputEvent.timestamp
                 modifierFlags:inputEvent.modifierFlags recognizer:nil];
}
- (void)updateWithPanRecognizer:(id)recognizer
{
    // TODO: Read translation only after the gesture backend exposes its coordinate-space contract.
    (void)recognizer;
}
@end
