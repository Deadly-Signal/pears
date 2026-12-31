// SPDX-License-Identifier: MIT
#import <AppKit/NSGestureRecognizer.h>
#import <AppKit/NSView.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSTouch.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSTimer.h>
#import <objc/message.h>
#import <objc/runtime.h>
#include <math.h>

static char PearsGestureViewKey;
static char PearsGestureNameKey;
static char PearsGestureStartKey;
static char PearsGestureLocationKey;
static char PearsGestureValuesKey;
static char PearsGestureTimerKey;
static char PearsGestureVelocityKey;
static char PearsGestureTouchesKey;

static NSArray *PearsGestureTouches(NSEvent *event)
{
    Ivar ivar = class_getInstanceVariable([event class], "_touches");
    id touches = ivar == NULL ? nil : object_getIvar(event, ivar);
    if ([touches isKindOfClass:[NSArray class]]) return touches;
    if ([touches respondsToSelector:@selector(allObjects)]) return [touches allObjects];
    return @[];
}

static NSArray *PearsGestureActiveTouches(NSEvent *event)
{
    NSMutableArray *active = [[NSMutableArray alloc] init];
    for (id touch in PearsGestureTouches(event)) {
        unsigned long long phase = 0;
        if ([touch respondsToSelector:@selector(phase)])
            phase = (unsigned long long)((NSUInteger (*)(id, SEL))objc_msgSend)(touch, @selector(phase));
        if (phase != 4 && phase != 5) [active addObject:touch];
    }
    return active;
}

static void PearsGestureStoreTouches(id object, NSEvent *event)
{
    objc_setAssociatedObject(object, &PearsGestureTouchesKey, PearsGestureActiveTouches(event),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static NSUInteger PearsGestureTouchCount(id object)
{
    return [objc_getAssociatedObject(object, &PearsGestureTouchesKey) count];
}

@interface NSGestureRecognizer (PearsGesturePrivate)
- (void)_setGestureState:(NSGestureRecognizerState)state;
- (void)_recordEvent:(NSEvent *)event;
- (void)_gestureTimerFired:(NSTimer *)timer;
@end

static NSPoint PearsGestureGetPoint(id object, const void *key);

static BOOL PearsGestureWithinMovement(id object, NSEvent *event, double limit)
{
    NSPoint start = PearsGestureGetPoint(object, &PearsGestureStartKey);
    NSPoint point = event.locationInWindow;
    double dx = point.x - start.x, dy = point.y - start.y;
    return dx * dx + dy * dy <= limit * limit;
}

static NSTimer *PearsGestureTimer(id object)
{
    return objc_getAssociatedObject(object, &PearsGestureTimerKey);
}

static void PearsGestureScheduleTimer(id object, double interval)
{
    [PearsGestureTimer(object) invalidate];
    NSTimer *timer = [NSTimer scheduledTimerWithTimeInterval:fmax(0.0, interval)
        target:object selector:@selector(_gestureTimerFired:) userInfo:@{} repeats:NO];
    objc_setAssociatedObject(object, &PearsGestureTimerKey, timer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void PearsGestureSetPoint(id object, const void *key, NSPoint point)
{
    NSValue *value = [NSValue valueWithBytes:&point objCType:@encode(NSPoint)];
    objc_setAssociatedObject(object, key, value, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static NSPoint PearsGestureGetPoint(id object, const void *key)
{
    NSValue *value = objc_getAssociatedObject(object, key);
    NSPoint point = NSZeroPoint;
    if (value != nil)
        [value getValue:&point];
    return point;
}

static NSMutableDictionary *PearsGestureValues(id object, BOOL create)
{
    NSMutableDictionary *values = objc_getAssociatedObject(object, &PearsGestureValuesKey);
    if (values == nil && create) {
        values = [[NSMutableDictionary alloc] init];
        objc_setAssociatedObject(object, &PearsGestureValuesKey, values,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return values;
}

static double PearsGestureNumber(id object, const char *key, double fallback)
{
    NSNumber *number = [PearsGestureValues(object, NO) objectForKey:[NSString stringWithUTF8String:key]];
    return number == nil ? fallback : number.doubleValue;
}

static void PearsGestureSetNumber(id object, const char *key, double value)
{
    [PearsGestureValues(object, YES) setObject:@(value) forKey:[NSString stringWithUTF8String:key]];
}

@implementation NSGestureRecognizer

- (instancetype)init { return [self initWithTarget:nil action:NULL]; }

- (instancetype)initWithTarget:(id)target action:(SEL)action
{
    self = [super init];
    if (self != nil) {
        _target = target;
        _action = action;
        _state_DO_NOT_USE_DIRECTLY = NSGestureRecognizerStatePossible;
        _gestureFlags.cancelsTouchesInView = 1;
        _gestureFlags.acceptsFailureRequirements = 1;
    }
    return self;
}

- (id)target { return _target; }
- (void)setTarget:(id)target { _target = target; }
- (SEL)action { return _action; }
- (void)setAction:(SEL)action { _action = action; }
- (NSGestureRecognizerState)state { return (NSGestureRecognizerState)_state_DO_NOT_USE_DIRECTLY; }
- (BOOL)isEnabled { return !_gestureFlags.disabled_DO_NOT_USE_DIRECTLY; }
- (void)setEnabled:(BOOL)enabled
{
    _gestureFlags.disabled_DO_NOT_USE_DIRECTLY = !enabled;
    if (!enabled && self.state != NSGestureRecognizerStatePossible)
        [self _setGestureState:NSGestureRecognizerStateCancelled];
}
- (id<NSGestureRecognizerDelegate>)delegate { return _delegate; }
- (void)setDelegate:(id<NSGestureRecognizerDelegate>)delegate { _delegate = delegate; }
- (NSView *)view { return objc_getAssociatedObject(self, &PearsGestureViewKey); }
- (void)setView:(NSView *)view
{
    NSView *old = self.view;
    if (old == view) return;
    if (old != nil)
        [old removeGestureRecognizer:self];
    objc_setAssociatedObject(self, &PearsGestureViewKey, view, OBJC_ASSOCIATION_ASSIGN);
    [self reset];
}
- (NSString *)name { return objc_getAssociatedObject(self, &PearsGestureNameKey); }
- (void)setName:(NSString *)name { objc_setAssociatedObject(self, &PearsGestureNameKey, name, OBJC_ASSOCIATION_COPY_NONATOMIC); }
- (BOOL)cancelsTouchesInView { return _gestureFlags.cancelsTouchesInView; }
- (void)setCancelsTouchesInView:(BOOL)value { _gestureFlags.cancelsTouchesInView = value; }

- (BOOL)delaysPrimaryMouseButtonEvents { return (_delayFlags & 1) != 0; }
- (void)setDelaysPrimaryMouseButtonEvents:(BOOL)value { if (value) _delayFlags |= 1; else _delayFlags &= ~1ULL; }
- (BOOL)delaysSecondaryMouseButtonEvents { return (_delayFlags & 2) != 0; }
- (void)setDelaysSecondaryMouseButtonEvents:(BOOL)value { if (value) _delayFlags |= 2; else _delayFlags &= ~2ULL; }
- (BOOL)delaysOtherMouseButtonEvents { return (_delayFlags & 4) != 0; }
- (void)setDelaysOtherMouseButtonEvents:(BOOL)value { if (value) _delayFlags |= 4; else _delayFlags &= ~4ULL; }
- (BOOL)delaysKeyEvents { return (_delayFlags & 8) != 0; }
- (void)setDelaysKeyEvents:(BOOL)value { if (value) _delayFlags |= 8; else _delayFlags &= ~8ULL; }
- (BOOL)delaysMagnificationEvents { return (_delayFlags & 16) != 0; }
- (void)setDelaysMagnificationEvents:(BOOL)value { if (value) _delayFlags |= 16; else _delayFlags &= ~16ULL; }
- (BOOL)delaysRotationEvents { return (_delayFlags & 32) != 0; }
- (void)setDelaysRotationEvents:(BOOL)value { if (value) _delayFlags |= 32; else _delayFlags &= ~32ULL; }

- (unsigned long long)modifierFlags { return PearsGestureNumber(self, "modifierFlags", 0); }
- (BOOL)canPreventGestureRecognizer:(NSGestureRecognizer *)other { (void)other; return YES; }
- (BOOL)canBePreventedByGestureRecognizer:(NSGestureRecognizer *)other { (void)other; return YES; }
- (void)requireOtherGestureToFail:(NSGestureRecognizer *)other
{
    if (other == nil || other == self) return;
    if (_failureRequirements == nil) _failureRequirements = [[NSMutableSet alloc] init];
    [_failureRequirements addObject:other];
}
- (void)removeFailureRequirement:(NSGestureRecognizer *)other
{
    if (other == nil)
        return;
    [_failureRequirements removeObject:other];
    [_failureDependents removeObject:other];
}
- (BOOL)shouldRequireFailureOfGestureRecognizer:(NSGestureRecognizer *)other
{
    id delegate = self.delegate;
    SEL selector = @selector(gestureRecognizer:shouldRequireFailureOfGestureRecognizer:);
    return other != nil && [delegate respondsToSelector:selector] &&
        ((BOOL (*)(id, SEL, id, id))objc_msgSend)(delegate, selector, self, other);
}
- (BOOL)shouldBeRequiredToFailByGestureRecognizer:(NSGestureRecognizer *)other
{
    id delegate = self.delegate;
    SEL selector = @selector(gestureRecognizer:shouldBeRequiredToFailByGestureRecognizer:);
    return other != nil && [delegate respondsToSelector:selector] &&
        ((BOOL (*)(id, SEL, id, id))objc_msgSend)(delegate, selector, self, other);
}

- (void)addTarget:(id)target action:(SEL)action
{
    if (target == nil || action == NULL) return;
    _target = target;
    _action = action;
}
- (void)removeTarget:(id)target action:(SEL)action
{
    if ((target == nil || target == _target) && (action == NULL || action == _action)) {
        _target = nil;
        _action = NULL;
    }
}

- (void)_setGestureState:(NSGestureRecognizerState)state
{
    if (!self.isEnabled || state == self.state) return;
    if (self.state == NSGestureRecognizerStateEnded ||
        self.state == NSGestureRecognizerStateCancelled ||
        self.state == NSGestureRecognizerStateFailed) return;
    if (state == NSGestureRecognizerStateBegan || state == NSGestureRecognizerStateChanged) {
        id delegate = self.delegate;
        SEL shouldBegin = @selector(gestureRecognizerShouldBegin:);
        if (self.state == NSGestureRecognizerStatePossible && [delegate respondsToSelector:shouldBegin] &&
            !((BOOL (*)(id, SEL, id))objc_msgSend)(delegate, shouldBegin, self)) {
            state = NSGestureRecognizerStateFailed;
        }
    }
    _state_DO_NOT_USE_DIRECTLY = state;
    _gestureFlags.delivered = 1;
    if (_target != nil && _action != NULL && [_target respondsToSelector:_action])
        ((void (*)(id, SEL, id))objc_msgSend)(_target, _action, self);
}

- (void)reset
{
    [PearsGestureTimer(self) invalidate];
    objc_setAssociatedObject(self, &PearsGestureTimerKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _state_DO_NOT_USE_DIRECTLY = NSGestureRecognizerStatePossible;
    objc_setAssociatedObject(self, &PearsGestureStartKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsGestureValuesKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsGestureTouchesKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)_gestureTimerFired:(NSTimer *)timer
{
    if (timer != PearsGestureTimer(self) || self.state != NSGestureRecognizerStatePossible) return;
    PearsGestureSetNumber(self, "timerExpired", 1);
    if ([self isKindOfClass:[NSClickGestureRecognizer class]]) {
        [self _setGestureState:NSGestureRecognizerStateFailed];
        return;
    }
    if ([self isKindOfClass:[NSPressGestureRecognizer class]] ||
        [self isKindOfClass:[NSLongClickGestureRecognizer class]])
        [self _setGestureState:NSGestureRecognizerStateBegan];
}
- (NSPoint)locationInView:(NSView *)view
{
    NSPoint point = PearsGestureGetPoint(self, &PearsGestureLocationKey);
    NSView *ownView = self.view;
    if (ownView != nil && view != ownView) point = [ownView convertPoint:point toView:view];
    return point;
}
- (void)_recordEvent:(NSEvent *)event
{
    if (event == nil) return;
    PearsGestureSetNumber(self, "modifierFlags", event.modifierFlags);
    PearsGestureSetPoint(self, &PearsGestureLocationKey, event.locationInWindow);
    if (self.state == NSGestureRecognizerStatePossible)
        PearsGestureSetPoint(self, &PearsGestureStartKey, event.locationInWindow);
}
- (void)mouseDown:(NSEvent *)event { [self _recordEvent:event]; }
- (void)rightMouseDown:(NSEvent *)event { [self mouseDown:event]; }
- (void)otherMouseDown:(NSEvent *)event { [self mouseDown:event]; }
- (void)mouseDragged:(NSEvent *)event { [self _recordEvent:event]; }
- (void)rightMouseDragged:(NSEvent *)event { [self mouseDragged:event]; }
- (void)otherMouseDragged:(NSEvent *)event { [self mouseDragged:event]; }
- (void)mouseUp:(NSEvent *)event { [self _recordEvent:event]; [self _setGestureState:NSGestureRecognizerStateEnded]; }
- (void)rightMouseUp:(NSEvent *)event { [self mouseUp:event]; }
- (void)otherMouseUp:(NSEvent *)event { [self mouseUp:event]; }
- (void)scrollWheel:(NSEvent *)event { [self _recordEvent:event]; }
- (void)magnifyWithEvent:(NSEvent *)event { [self _recordEvent:event]; }
- (void)rotateWithEvent:(NSEvent *)event { [self _recordEvent:event]; }
- (void)swipeWithEvent:(NSEvent *)event { [self _recordEvent:event]; }
- (void)pressureChangeWithEvent:(NSEvent *)event { [self _recordEvent:event]; }
- (void)touchesBeganWithEvent:(NSEvent *)event { [self _recordEvent:event]; }
- (void)touchesMovedWithEvent:(NSEvent *)event { [self _recordEvent:event]; }
- (void)touchesEndedWithEvent:(NSEvent *)event { [self _recordEvent:event]; [self _setGestureState:NSGestureRecognizerStateEnded]; }
- (void)touchesCancelledWithEvent:(NSEvent *)event { [self _recordEvent:event]; [self _setGestureState:NSGestureRecognizerStateCancelled]; }
@end

@implementation NSClickGestureRecognizer
- (void)mouseDown:(NSEvent *)event
{
    [super mouseDown:event];
    if (self.state != NSGestureRecognizerStatePossible) return;
    long long count = event.clickCount > 0 ? event.clickCount : 1;
    PearsGestureSetNumber(self, "clickCurrentCount", count);
    PearsGestureSetNumber(self, "clickButton", event.buttonNumber);
    PearsGestureSetNumber(self, "clickStartTime", event.timestamp);
}
- (void)touchesBeganWithEvent:(NSEvent *)event
{
    [self _recordEvent:event];
    PearsGestureStoreTouches(self, event);
    if (PearsGestureTouchCount(self) != (NSUInteger)self.numberOfTouchesRequired)
        [self _setGestureState:NSGestureRecognizerStateFailed];
}
- (void)mouseDragged:(NSEvent *)event
{
    [self _recordEvent:event];
    if (!PearsGestureWithinMovement(self, event, self.allowableMovement))
        [self _setGestureState:NSGestureRecognizerStateFailed];
}
- (void)mouseUp:(NSEvent *)event
{
    [self _recordEvent:event];
    if (self.state != NSGestureRecognizerStatePossible) return;
    unsigned long long mask = self.buttonMask;
    NSInteger button = (NSInteger)PearsGestureNumber(self, "clickButton", event.buttonNumber);
    if (button < 0 || button >= 64 || (mask & (1ULL << button)) == 0 ||
        !PearsGestureWithinMovement(self, event, self.allowableMovement)) {
        [self _setGestureState:NSGestureRecognizerStateFailed];
        return;
    }
    long long count = (long long)PearsGestureNumber(self, "clickCurrentCount", event.clickCount);
    if (count >= self.numberOfClicksRequired) [self _setGestureState:NSGestureRecognizerStateEnded];
    else PearsGestureScheduleTimer(self, 0.5);
}
#define CLICK_DOUBLE(PROP, SETTER, KEY, DEFAULT) \
- (double)PROP { return PearsGestureNumber(self, KEY, DEFAULT); } \
- (void)SETTER:(double)value { PearsGestureSetNumber(self, KEY, value); }
CLICK_DOUBLE(allowableMovement, setAllowableMovement, "clickMovement", 10.0)
#undef CLICK_DOUBLE
- (long long)behavior { return PearsGestureNumber(self, "clickBehavior", 0); }
- (void)setBehavior:(long long)value { PearsGestureSetNumber(self, "clickBehavior", value); }
- (unsigned long long)buttonMask { return PearsGestureNumber(self, "clickButtonMask", 1); }
- (void)setButtonMask:(unsigned long long)value { PearsGestureSetNumber(self, "clickButtonMask", value); }
- (long long)numberOfClicksRequired { return PearsGestureNumber(self, "clickCountRequired", 1); }
- (void)setNumberOfClicksRequired:(long long)value { PearsGestureSetNumber(self, "clickCountRequired", value); }
- (long long)numberOfTouchesRequired { return PearsGestureNumber(self, "clickTouchesRequired", 1); }
- (void)setNumberOfTouchesRequired:(long long)value { PearsGestureSetNumber(self, "clickTouchesRequired", value); }
- (long long)stage { return self.state; }
- (double)pressure { return 0.0; }
- (double)stageTransition { return 0.0; }
@end

@implementation NSPanGestureRecognizer
- (void)touchesBeganWithEvent:(NSEvent *)event
{
    [self _recordEvent:event];
    PearsGestureStoreTouches(self, event);
    if (PearsGestureTouchCount(self) > 0 &&
        PearsGestureTouchCount(self) != (NSUInteger)self.numberOfTouchesRequired)
        [self _setGestureState:NSGestureRecognizerStateFailed];
}
- (void)touchesMovedWithEvent:(NSEvent *)event
{
    NSArray *touches = PearsGestureActiveTouches(event);
    NSArray *previous = objc_getAssociatedObject(self, &PearsGestureTouchesKey);
    if (touches.count != (NSUInteger)self.numberOfTouchesRequired) {
        [self _setGestureState:NSGestureRecognizerStateFailed];
        return;
    }
    NSPoint before = NSZeroPoint, after = NSZeroPoint;
    NSUInteger count = 0;
    for (id touch in touches) {
        NSPoint p = ((NSPoint (*)(id, SEL))objc_msgSend)(touch, @selector(normalizedPosition));
        after.x += p.x; after.y += p.y;
        for (id old in previous) {
            id oldIdentity = ((id (*)(id, SEL))objc_msgSend)(old, @selector(identity));
            id identity = ((id (*)(id, SEL))objc_msgSend)(touch, @selector(identity));
            if (oldIdentity == identity || [oldIdentity isEqual:identity]) {
                NSPoint q = ((NSPoint (*)(id, SEL))objc_msgSend)(old, @selector(normalizedPosition));
                before.x += q.x; before.y += q.y;
                break;
            }
        }
        count++;
    }
    if (count == 0) return;
    before.x /= count; before.y /= count; after.x /= count; after.y /= count;
    NSPoint priorLocation = PearsGestureGetPoint(self, &PearsGestureLocationKey);
    [self _recordEvent:event];
    PearsGestureSetPoint(self, &PearsGestureVelocityKey,
        NSMakePoint(priorLocation.x + after.x - before.x, priorLocation.y + after.y - before.y));
    PearsGestureStoreTouches(self, event);
    [self _setGestureState:self.state == NSGestureRecognizerStatePossible ?
        NSGestureRecognizerStateBegan : NSGestureRecognizerStateChanged];
}
- (void)mouseDragged:(NSEvent *)event
{
    double previousTime = PearsGestureNumber(self, "panTime", event.timestamp);
    NSPoint previous = PearsGestureGetPoint(self, &PearsGestureLocationKey);
    double elapsed = event.timestamp - previousTime;
    if (elapsed > 0) {
        PearsGestureSetPoint(self, &PearsGestureVelocityKey, NSMakePoint(
            (event.locationInWindow.x - previous.x) / elapsed,
            (event.locationInWindow.y - previous.y) / elapsed));
    }
    PearsGestureSetNumber(self, "panTime", event.timestamp);
    [self _recordEvent:event];
    [self _setGestureState:self.state == NSGestureRecognizerStatePossible ?
        NSGestureRecognizerStateBegan : NSGestureRecognizerStateChanged];
}
- (NSPoint)translationInView:(NSView *)view
{
    NSPoint origin = PearsGestureGetPoint(self, &PearsGestureStartKey);
    NSPoint current = [self locationInView:nil];
    if (view != nil && self.view != nil) {
        origin = [self.view convertPoint:origin fromView:nil];
        current = [self.view convertPoint:current fromView:nil];
        origin = [self.view convertPoint:origin toView:view];
        current = [self.view convertPoint:current toView:view];
    }
    return NSMakePoint(current.x - origin.x, current.y - origin.y);
}
- (void)setTranslation:(NSPoint)p inView:(NSView *)view { (void)view; NSPoint current = [self locationInView:nil]; PearsGestureSetPoint(self, &PearsGestureStartKey, NSMakePoint(current.x-p.x, current.y-p.y)); }
- (NSPoint)velocityInView:(NSView *)view
{
    NSPoint velocity = PearsGestureGetPoint(self, &PearsGestureVelocityKey);
    if (view != nil && self.view != nil && view != self.view) {
        NSPoint zero = [self.view convertPoint:NSZeroPoint toView:view];
        NSPoint endpoint = [self.view convertPoint:velocity toView:view];
        velocity = NSMakePoint(endpoint.x - zero.x, endpoint.y - zero.y);
    }
    return velocity;
}
- (unsigned long long)buttonMask { return PearsGestureNumber(self, "panButtonMask", 1); }
- (void)setButtonMask:(unsigned long long)value { PearsGestureSetNumber(self, "panButtonMask", value); }
- (long long)numberOfTouchesRequired { return PearsGestureNumber(self, "panTouches", 1); }
- (void)setNumberOfTouchesRequired:(long long)value { PearsGestureSetNumber(self, "panTouches", value); }
@end

@implementation NSPressGestureRecognizer
- (void)touchesBeganWithEvent:(NSEvent *)event
{
    [self _recordEvent:event];
    NSArray *active = PearsGestureActiveTouches(event);
    objc_setAssociatedObject(self, &PearsGestureTouchesKey, active,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (active.count != (NSUInteger)self.numberOfTouchesRequired) {
        [self _setGestureState:NSGestureRecognizerStateFailed];
        return;
    }
    [PearsGestureTimer(self) invalidate];
    PearsGestureScheduleTimer(self, self.minimumPressDuration);
}
- (void)touchesMovedWithEvent:(NSEvent *)event
{
    [self _recordEvent:event];
    NSArray *active = PearsGestureActiveTouches(event);
    objc_setAssociatedObject(self, &PearsGestureTouchesKey, active,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (active.count != (NSUInteger)self.numberOfTouchesRequired ||
        (self.cancelPastAllowableMovement &&
         !PearsGestureWithinMovement(self, event, self.allowableMovement))) {
        [PearsGestureTimer(self) invalidate];
        [self _setGestureState:NSGestureRecognizerStateFailed];
    }
}
- (void)touchesEndedWithEvent:(NSEvent *)event
{
    [self _recordEvent:event];
    [PearsGestureTimer(self) invalidate];
    objc_setAssociatedObject(self, &PearsGestureTouchesKey, @[],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _setGestureState:self.state == NSGestureRecognizerStatePossible ?
        NSGestureRecognizerStateFailed : NSGestureRecognizerStateEnded];
}
- (void)touchesCancelledWithEvent:(NSEvent *)event
{
    [self _recordEvent:event];
    [PearsGestureTimer(self) invalidate];
    objc_setAssociatedObject(self, &PearsGestureTouchesKey, @[],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _setGestureState:NSGestureRecognizerStateCancelled];
}
- (void)mouseDown:(NSEvent *)event
{
    [super mouseDown:event];
    NSInteger button = event.buttonNumber;
    if (button < 0 || button >= 64 || (self.buttonMask & (1ULL << button)) == 0) {
        [self _setGestureState:NSGestureRecognizerStateFailed];
        return;
    }
    PearsGestureSetNumber(self, "pressStartTime", event.timestamp);
    PearsGestureSetNumber(self, "pressCancelMovement", 1);
    PearsGestureScheduleTimer(self, self.minimumPressDuration);
}
- (void)mouseDragged:(NSEvent *)event
{
    [self _recordEvent:event];
    if (self.cancelPastAllowableMovement &&
        !PearsGestureWithinMovement(self, event, self.allowableMovement)) {
        [PearsGestureTimer(self) invalidate];
        [self _setGestureState:NSGestureRecognizerStateFailed];
    }
}
- (void)mouseUp:(NSEvent *)event
{
    [self _recordEvent:event];
    [PearsGestureTimer(self) invalidate];
    if (self.state == NSGestureRecognizerStatePossible) [self _setGestureState:NSGestureRecognizerStateFailed];
    else [self _setGestureState:NSGestureRecognizerStateEnded];
}
- (BOOL)cancelPastAllowableMovement { return PearsGestureNumber(self, "pressCancelMovement", 1) != 0; }
- (void)setCancelPastAllowableMovement:(BOOL)value { PearsGestureSetNumber(self, "pressCancelMovement", value); }
- (unsigned long long)buttonMask { return PearsGestureNumber(self, "pressButtonMask", 1); }
- (void)setButtonMask:(unsigned long long)value { PearsGestureSetNumber(self, "pressButtonMask", value); }
- (double)minimumPressDuration { return PearsGestureNumber(self, "pressDuration", 0.5); }
- (void)setMinimumPressDuration:(double)value
{
    PearsGestureSetNumber(self, "pressDuration", isfinite(value) ? fmax(0.0, value) : 0.5);
}
- (double)allowableMovement { return PearsGestureNumber(self, "pressMovement", 10); }
- (void)setAllowableMovement:(double)value
{
    PearsGestureSetNumber(self, "pressMovement", isfinite(value) ? fmax(0.0, value) : 10.0);
}
- (long long)numberOfTouchesRequired { return PearsGestureNumber(self, "pressTouches", 1); }
- (void)setNumberOfTouchesRequired:(long long)value
{
    PearsGestureSetNumber(self, "pressTouches", value > 0 ? value : 1);
}
- (NSArray *)touches { return objc_getAssociatedObject(self, &PearsGestureTouchesKey) ?: @[]; }
@end

@implementation NSMagnificationGestureRecognizer
- (double)magnification { return PearsGestureNumber(self, "magnification", 0); }
- (void)setMagnification:(double)value { PearsGestureSetNumber(self, "magnification", value); [self _setGestureState:self.state == NSGestureRecognizerStatePossible ? NSGestureRecognizerStateBegan : NSGestureRecognizerStateChanged]; }
- (NSPoint)translationInView:(NSView *)view
{
    NSPoint p = PearsGestureGetPoint(self, &PearsGestureLocationKey);
    if (view != nil && self.view != nil && view != self.view) p = [self.view convertPoint:p toView:view];
    return p;
}
- (void)setTranslation:(NSPoint)value inView:(NSView *)view
{
    if (view != nil && self.view != nil && view != self.view) value = [view convertPoint:value toView:self.view];
    PearsGestureSetPoint(self, &PearsGestureLocationKey, value);
}
- (void)magnifyWithEvent:(NSEvent *)event
{
    [super magnifyWithEvent:event];
    NSPoint translation = [self translationInView:nil];
    PearsGestureSetPoint(self, &PearsGestureLocationKey,
                         NSMakePoint(translation.x + event.deltaX, translation.y + event.deltaY));
    self.magnification = self.magnification + event.deltaY;
}
- (void)touchesMovedWithEvent:(NSEvent *)event
{
    NSArray *touches = PearsGestureActiveTouches(event);
    if (touches.count != 2) { if (touches.count > 0) [self _setGestureState:NSGestureRecognizerStateFailed]; return; }
    id first = [touches objectAtIndex:0], second = [touches objectAtIndex:1];
    NSPoint a = ((NSPoint (*)(id, SEL))objc_msgSend)(first, @selector(normalizedPosition));
    NSPoint b = ((NSPoint (*)(id, SEL))objc_msgSend)(second, @selector(normalizedPosition));
    double distance = hypot(b.x-a.x, b.y-a.y);
    double prior = PearsGestureNumber(self, "pinchDistance", 0);
    if (prior > 0) self.magnification += distance / prior - 1.0;
    else PearsGestureSetNumber(self, "pinchInitialDistance", distance);
    PearsGestureSetNumber(self, "pinchDistance", distance);
    PearsGestureStoreTouches(self, event);
}
@end
@implementation NSRotationGestureRecognizer
- (double)rotation { return PearsGestureNumber(self, "rotation", 0); }
- (void)setRotation:(double)value { PearsGestureSetNumber(self, "rotation", value); [self _setGestureState:self.state == NSGestureRecognizerStatePossible ? NSGestureRecognizerStateBegan : NSGestureRecognizerStateChanged]; }
- (double)rotationInDegrees { return self.rotation * (180.0 / M_PI); }
- (void)setRotationInDegrees:(double)value { self.rotation = value * (M_PI / 180.0); }
- (void)rotateWithEvent:(NSEvent *)event { [super rotateWithEvent:event]; self.rotation += event.deltaZ; }
- (void)touchesMovedWithEvent:(NSEvent *)event
{
    NSArray *touches = PearsGestureActiveTouches(event);
    if (touches.count != 2) { if (touches.count > 0) [self _setGestureState:NSGestureRecognizerStateFailed]; return; }
    NSPoint a = ((NSPoint (*)(id, SEL))objc_msgSend)([touches objectAtIndex:0], @selector(normalizedPosition));
    NSPoint b = ((NSPoint (*)(id, SEL))objc_msgSend)([touches objectAtIndex:1], @selector(normalizedPosition));
    double angle = atan2(b.y-a.y, b.x-a.x);
    double previous = PearsGestureNumber(self, "rotationTouchAngle", angle);
    double delta = angle - previous;
    while (delta > M_PI) delta -= 2*M_PI;
    while (delta < -M_PI) delta += 2*M_PI;
    if (PearsGestureNumber(self, "rotationTouchSeen", 0)) self.rotation += delta;
    PearsGestureSetNumber(self, "rotationTouchSeen", 1);
    PearsGestureSetNumber(self, "rotationTouchAngle", angle);
    PearsGestureStoreTouches(self, event);
}
@end
@implementation NSSwipeGestureRecognizer
- (void)mouseDown:(NSEvent *)event
{
    [super mouseDown:event];
    NSInteger button = event.buttonNumber;
    if (button < 0 || button >= 64 || (self.buttonMask & (1ULL << button)) == 0) {
        [self _setGestureState:NSGestureRecognizerStateFailed]; return;
    }
    PearsGestureSetNumber(self, "swipeStartTime", event.timestamp);
}
- (void)mouseDragged:(NSEvent *)event
{
    if (self.state != NSGestureRecognizerStatePossible) return;
    [self _recordEvent:event];
    double elapsed = event.timestamp - PearsGestureNumber(self, "swipeStartTime", event.timestamp);
    NSPoint start = self.startPoint, now = event.locationInWindow;
    double dx = now.x - start.x, dy = now.y - start.y;
    double primary = fmax(fabs(dx), fabs(dy)), secondary = fmin(fabs(dx), fabs(dy));
    double minPrimary = fmax(0, self.minimumPrimaryMovement -
        self.rateOfMinimumMovementDecay * elapsed);
    double maxPrimary = fmax(minPrimary, self.maximumPrimaryMovement -
        self.rateOfMaximumMovementDecay * elapsed);
    double maxSecondary = fmax(0, self.maximumSecondaryMovement -
        self.rateOfMaximumMovementDecay * elapsed);
    if (elapsed > self.maximumDuration || primary > maxPrimary || secondary > maxSecondary) {
        [self _setGestureState:NSGestureRecognizerStateFailed]; return;
    }
    if (primary < minPrimary || secondary < self.minimumSecondaryMovement ||
        primary < self.allowedPrimaryMovementSlop) return;
    unsigned long long direction = dx >= 0 ? 1 : 2;
    if (fabs(dy) > fabs(dx)) direction = dy >= 0 ? 4 : 8;
    if (self.direction != 0 && (self.direction & direction) == 0) {
        [self _setGestureState:NSGestureRecognizerStateFailed]; return;
    }
    [self _setGestureState:NSGestureRecognizerStateEnded];
}
- (NSPoint)startPoint { return PearsGestureGetPoint(self, &PearsGestureStartKey); }
#define SWIPE_PROP(NAME, SETTER, KEY, DEF) \
- (double)NAME { return PearsGestureNumber(self, KEY, DEF); } \
- (void)SETTER:(double)value { PearsGestureSetNumber(self, KEY, value); }
SWIPE_PROP(maximumDuration, setMaximumDuration, "swipeMaxDuration", 1)
SWIPE_PROP(minimumPrimaryMovement, setMinimumPrimaryMovement, "swipeMinPrimary", 20)
SWIPE_PROP(maximumPrimaryMovement, setMaximumPrimaryMovement, "swipeMaxPrimary", 1e9)
SWIPE_PROP(minimumSecondaryMovement, setMinimumSecondaryMovement, "swipeMinSecondary", 0)
SWIPE_PROP(maximumSecondaryMovement, setMaximumSecondaryMovement, "swipeMaxSecondary", 1e9)
SWIPE_PROP(rateOfMinimumMovementDecay, setRateOfMinimumMovementDecay, "swipeMinDecay", 0)
SWIPE_PROP(rateOfMaximumMovementDecay, setRateOfMaximumMovementDecay, "swipeMaxDecay", 0)
SWIPE_PROP(allowedPrimaryMovementSlop, setAllowedPrimaryMovementSlop, "swipeSlop", 0)
#undef SWIPE_PROP
- (unsigned long long)buttonMask { return PearsGestureNumber(self, "swipeButtonMask", 1); }
- (void)setButtonMask:(unsigned long long)value { PearsGestureSetNumber(self, "swipeButtonMask", value); }
- (unsigned long long)direction { return PearsGestureNumber(self, "swipeDirection", 0); }
- (void)setDirection:(unsigned long long)value { PearsGestureSetNumber(self, "swipeDirection", value); }
- (unsigned long long)numberOfTouchesRequired { return PearsGestureNumber(self, "swipeTouches", 1); }
- (void)setNumberOfTouchesRequired:(unsigned long long)value { PearsGestureSetNumber(self, "swipeTouches", value); }
@end
@implementation NSLongClickGestureRecognizer
// Touch recognition remains single-touch; Tahoe exposes no configurable count here.
- (void)touchesBeganWithEvent:(NSEvent *)event
{
    [self _recordEvent:event];
    PearsGestureStoreTouches(self, event);
    if (PearsGestureTouchCount(self) != 1)
        [self _setGestureState:NSGestureRecognizerStateFailed];
}
- (void)mouseDown:(NSEvent *)event
{
    [self _recordEvent:event];
    NSInteger button = event.buttonNumber;
    if (button < 0 || button >= 64 || (self.buttonMask & (1ULL << button)) == 0) {
        [self _setGestureState:NSGestureRecognizerStateFailed]; return;
    }
    PearsGestureScheduleTimer(self, self.minimumPressDuration);
}
- (void)mouseDragged:(NSEvent *)event
{
    [self _recordEvent:event];
    if (!PearsGestureWithinMovement(self, event, self.allowableMovement)) {
        [PearsGestureTimer(self) invalidate];
        [self _setGestureState:NSGestureRecognizerStateFailed];
    }
}
- (void)mouseUp:(NSEvent *)event
{
    [self _recordEvent:event];
    [PearsGestureTimer(self) invalidate];
    if (self.state == NSGestureRecognizerStatePossible) [self _setGestureState:NSGestureRecognizerStateFailed];
    else [self _setGestureState:NSGestureRecognizerStateEnded];
}
- (unsigned long long)buttonMask { return PearsGestureNumber(self, "longButtonMask", 1); }
- (void)setButtonMask:(unsigned long long)value { PearsGestureSetNumber(self, "longButtonMask", value); }
- (double)minimumPressDuration { return PearsGestureNumber(self, "longDuration", 0.5); }
- (void)setMinimumPressDuration:(double)value { PearsGestureSetNumber(self, "longDuration", value); }
- (double)allowableMovement { return PearsGestureNumber(self, "longMovement", 10); }
- (void)setAllowableMovement:(double)value { PearsGestureSetNumber(self, "longMovement", value); }
@end
@implementation NSImmediateActionGestureRecognizer
// TODO: Connect force-click stages to the OS HID monitor delivery path, which
// is not exposed by this runtime.
- (long long)style { return PearsGestureNumber(self, "immediateStyle", 0); }
- (void)setStyle:(long long)value { PearsGestureSetNumber(self, "immediateStyle", value); }
- (void)pressureChangeWithEvent:(NSEvent *)event
{
    [self _recordEvent:event];
    PearsGestureSetNumber(self, "immediatePressure", event.pressure);
    long long oldStage = PearsGestureNumber(self, "immediateStage", 0);
    long long stage = event.pressure >= 0.75 ? 2 : event.pressure >= 0.5 ? 1 : 0;
    PearsGestureSetNumber(self, "immediateStage", stage);
    PearsGestureSetNumber(self, "immediateStageTransition",
                          stage == 0 ? event.pressure / 0.5 : (event.pressure - 0.5) / 0.25);
    Ivar controllerIvar = class_getInstanceVariable([self class], "_animationController");
    id controller = controllerIvar == NULL ? nil : object_getIvar(self, controllerIvar);
    SEL callback = stage > oldStage ? @selector(gestureRecognizerDidBegin:) :
                   stage < oldStage ? @selector(gestureRecognizerDidEnd:) : NULL;
    if (callback != NULL && [controller respondsToSelector:callback])
        ((void (*)(id, SEL, id))objc_msgSend)(controller, callback, self);
    if (stage > 0)
        [self _setGestureState:self.state == NSGestureRecognizerStatePossible ?
            NSGestureRecognizerStateBegan : NSGestureRecognizerStateChanged];
}
@end
@implementation NSAcceleratorGestureRecognizer
- (void)pressureChangeWithEvent:(NSEvent *)event
{
    [self _recordEvent:event];
    double pressure = event.pressure;
    PearsGestureSetNumber(self, "acceleratorPressure", pressure);
    PearsGestureSetNumber(self, "acceleratorStage", pressure >= 0.75 ? 2 : pressure >= 0.5 ? 1 : 0);
    [self _setGestureState:pressure >= 0.5 ?
        (self.state == NSGestureRecognizerStatePossible ? NSGestureRecognizerStateBegan : NSGestureRecognizerStateChanged) :
        self.state];
}
- (long long)stage { return PearsGestureNumber(self, "acceleratorStage", 0); }
- (double)pressure { return PearsGestureNumber(self, "acceleratorPressure", 0); }
@end
@implementation NSPressureSensitivePanGestureRecognizer
- (double)defaultPressure { return PearsGestureNumber(self, "defaultPressure", 0.5); }
- (void)setDefaultPressure:(double)value { PearsGestureSetNumber(self, "defaultPressure", value); }
- (BOOL)recognizesOnPressureChange { return PearsGestureNumber(self, "recognizesPressure", 0) != 0.0; }
- (void)setRecognizesOnPressureChange:(BOOL)value { PearsGestureSetNumber(self, "recognizesPressure", value); }
- (double)pressure { return PearsGestureNumber(self, "pressure", 0); }
- (void)pressureChangeWithEvent:(NSEvent *)event
{
    [self _recordEvent:event];
    PearsGestureSetNumber(self, "pressure", event.pressure);
    if (self.recognizesOnPressureChange && event.pressure >= self.defaultPressure)
        [self mouseDragged:event];
}
@end
@implementation NSPulseGestureRecognizer
- (BOOL)recognizesOnMouseDown { return PearsGestureNumber(self, "pulseDown", 0) != 0.0; }
- (void)setRecognizesOnMouseDown:(BOOL)value { PearsGestureSetNumber(self, "pulseDown", value); }
- (double)pressure { return PearsGestureNumber(self, "pulsePressure", 0); }
- (long long)stage { return PearsGestureNumber(self, "pulseStage", 0); }
- (double)stageTransition { return PearsGestureNumber(self, "pulseTransition", 0); }
- (void)pressureChangeWithEvent:(NSEvent *)event
{
    [self _recordEvent:event];
    double pressure = event.pressure;
    long long stage = pressure >= 0.75 ? 2 : pressure >= 0.5 ? 1 : 0;
    PearsGestureSetNumber(self, "pulsePressure", pressure);
    PearsGestureSetNumber(self, "pulseStage", stage);
    PearsGestureSetNumber(self, "pulseTransition", stage == 0 ? pressure / 0.5 : (pressure - 0.5) / 0.25);
    if (stage > 0) [self _setGestureState:self.state == NSGestureRecognizerStatePossible ?
        NSGestureRecognizerStateBegan : NSGestureRecognizerStateChanged];
}
@end
