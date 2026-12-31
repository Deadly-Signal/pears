// SPDX-License-Identifier: MIT
#import <AppKit/NSGestureRecognizer.h>
#import <AppKit/NSView.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSValue.h>
#import <objc/message.h>
#import <objc/runtime.h>
#include <math.h>

static char PearsGestureViewKey;
static char PearsGestureNameKey;
static char PearsGestureStartKey;
static char PearsGestureLocationKey;
static char PearsGestureValuesKey;

@interface NSGestureRecognizer (PearsGesturePrivate)
- (void)_setGestureState:(NSGestureRecognizerState)state;
- (void)_recordEvent:(NSEvent *)event;
@end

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
    _state_DO_NOT_USE_DIRECTLY = NSGestureRecognizerStatePossible;
    objc_setAssociatedObject(self, &PearsGestureStartKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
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
// TODO: Add timer-backed multi-click recognition and enforce movement/button thresholds.
- (void)mouseDown:(NSEvent *)event { [super mouseDown:event]; }
- (void)mouseUp:(NSEvent *)event
{
    [self _recordEvent:event];
    if (self.state == NSGestureRecognizerStatePossible) [self _setGestureState:NSGestureRecognizerStateEnded];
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
// TODO: Add touch-count tracking and timestamped velocity filtering.
- (void)mouseDragged:(NSEvent *)event
{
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
- (NSPoint)velocityInView:(NSView *)view { (void)view; return NSZeroPoint; }
- (unsigned long long)buttonMask { return PearsGestureNumber(self, "panButtonMask", 1); }
- (void)setButtonMask:(unsigned long long)value { PearsGestureSetNumber(self, "panButtonMask", value); }
- (long long)numberOfTouchesRequired { return PearsGestureNumber(self, "panTouches", 1); }
- (void)setNumberOfTouchesRequired:(long long)value { PearsGestureSetNumber(self, "panTouches", value); }
@end

@implementation NSPressGestureRecognizer
// TODO: Start/cancel the minimum-duration timer and enforce allowable movement.
- (void)mouseDown:(NSEvent *)event { [super mouseDown:event]; }
- (void)mouseUp:(NSEvent *)event { [self _recordEvent:event]; if (self.state == NSGestureRecognizerStatePossible) [self _setGestureState:NSGestureRecognizerStateFailed]; else [self _setGestureState:NSGestureRecognizerStateEnded]; }
- (BOOL)cancelPastAllowableMovement { return YES; }
- (void)setCancelPastAllowableMovement:(BOOL)value { (void)value; }
- (unsigned long long)buttonMask { return PearsGestureNumber(self, "pressButtonMask", 1); }
- (void)setButtonMask:(unsigned long long)value { PearsGestureSetNumber(self, "pressButtonMask", value); }
- (double)minimumPressDuration { return PearsGestureNumber(self, "pressDuration", 0.5); }
- (void)setMinimumPressDuration:(double)value { PearsGestureSetNumber(self, "pressDuration", value); }
- (double)allowableMovement { return PearsGestureNumber(self, "pressMovement", 10); }
- (void)setAllowableMovement:(double)value { PearsGestureSetNumber(self, "pressMovement", value); }
- (long long)numberOfTouchesRequired { return PearsGestureNumber(self, "pressTouches", 1); }
- (void)setNumberOfTouchesRequired:(long long)value { PearsGestureSetNumber(self, "pressTouches", value); }
- (NSArray *)touches { return @[]; }
@end

@implementation NSMagnificationGestureRecognizer
// TODO: Derive pinch scale and translation from tracked touch pairs.
- (double)magnification { return PearsGestureNumber(self, "magnification", 0); }
- (void)setMagnification:(double)value { PearsGestureSetNumber(self, "magnification", value); [self _setGestureState:self.state == NSGestureRecognizerStatePossible ? NSGestureRecognizerStateBegan : NSGestureRecognizerStateChanged]; }
- (NSPoint)translationInView:(NSView *)view { (void)view; return NSZeroPoint; }
- (void)setTranslation:(NSPoint)value inView:(NSView *)view { (void)value; (void)view; }
- (void)magnifyWithEvent:(NSEvent *)event { [super magnifyWithEvent:event]; self.magnification = self.magnification + event.deltaY; }
@end
@implementation NSRotationGestureRecognizer
// TODO: Derive rotation from tracked touch-pair angles.
- (double)rotation { return PearsGestureNumber(self, "rotation", 0); }
- (void)setRotation:(double)value { PearsGestureSetNumber(self, "rotation", value); [self _setGestureState:self.state == NSGestureRecognizerStatePossible ? NSGestureRecognizerStateBegan : NSGestureRecognizerStateChanged]; }
- (double)rotationInDegrees { return self.rotation * (180.0 / M_PI); }
- (void)setRotationInDegrees:(double)value { self.rotation = value * (M_PI / 180.0); }
- (void)rotateWithEvent:(NSEvent *)event { [super rotateWithEvent:event]; self.rotation += event.deltaZ; }
@end
@implementation NSSwipeGestureRecognizer
// TODO: Enforce directional movement, duration, and movement-slop limits before recognition.
- (void)mouseDragged:(NSEvent *)event { [super mouseDragged:event]; if (self.state == NSGestureRecognizerStateBegan) [self _setGestureState:NSGestureRecognizerStateEnded]; }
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
// TODO: Reuse the press timer/movement recognizer and report a long-click only after timeout.
- (unsigned long long)buttonMask { return PearsGestureNumber(self, "longButtonMask", 1); }
- (void)setButtonMask:(unsigned long long)value { PearsGestureSetNumber(self, "longButtonMask", value); }
- (double)minimumPressDuration { return PearsGestureNumber(self, "longDuration", 0.5); }
- (void)setMinimumPressDuration:(double)value { PearsGestureSetNumber(self, "longDuration", value); }
- (double)allowableMovement { return PearsGestureNumber(self, "longMovement", 10); }
- (void)setAllowableMovement:(double)value { PearsGestureSetNumber(self, "longMovement", value); }
@end
@implementation NSImmediateActionGestureRecognizer
// TODO: Implement force-click monitoring and animation-controller callbacks.
- (long long)style { return PearsGestureNumber(self, "immediateStyle", 0); }
- (void)setStyle:(long long)value { PearsGestureSetNumber(self, "immediateStyle", value); }
@end
@implementation NSAcceleratorGestureRecognizer
// TODO: Derive force stage and pressure from tablet/pressure events.
- (long long)stage { return self.state; }
- (double)pressure { return 0; }
@end
@implementation NSPressureSensitivePanGestureRecognizer
// TODO: Preserve device pressure and default-pressure threshold semantics.
- (double)defaultPressure { return PearsGestureNumber(self, "defaultPressure", 0.5); }
- (void)setDefaultPressure:(double)value { PearsGestureSetNumber(self, "defaultPressure", value); }
- (BOOL)recognizesOnPressureChange { return PearsGestureNumber(self, "recognizesPressure", 0) != 0.0; }
- (void)setRecognizesOnPressureChange:(BOOL)value { PearsGestureSetNumber(self, "recognizesPressure", value); }
- (double)pressure { return PearsGestureNumber(self, "pressure", 0); }
- (void)pressureChangeWithEvent:(NSEvent *)event { PearsGestureSetNumber(self, "pressure", event.pressure); if (self.recognizesOnPressureChange) [self mouseDragged:event]; }
@end
@implementation NSPulseGestureRecognizer
// TODO: Drive pulse stages and transition values from tablet pressure events.
- (BOOL)recognizesOnMouseDown { return PearsGestureNumber(self, "pulseDown", 0) != 0.0; }
- (void)setRecognizesOnMouseDown:(BOOL)value { PearsGestureSetNumber(self, "pulseDown", value); }
- (double)pressure { return 0; }
- (long long)stage { return self.state; }
- (double)stageTransition { return 0; }
@end
