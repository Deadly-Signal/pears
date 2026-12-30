// SPDX-License-Identifier: MIT
#import <AppKit/NSEvent.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

static char NSEventPreciseScrollingKey;
static char NSEventScrollPhaseKey;
static char NSEventMomentumPhaseKey;
static char NSEventCharactersKey;
static char NSEventUnmodifiedCharactersKey;

@implementation NSEvent {
}
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
{
    self = [super init];
    if (self != nil) {
        _type = type;
        _data.key.keyCode = keyCode;
    }
    return self;
}
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button
{
    self = [self initPearsWithType:type keyCode:keyCode];
    if (self != nil) {
        _location = location;
        _data.mouse.buttonNumber = (short)button;
    }
    return self;
}
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button
                           deltaX:(double)deltaX deltaY:(double)deltaY
                          precise:(BOOL)precise modifierFlags:(NSEventModifierFlags)flags
{
    self = [self initPearsWithType:type keyCode:keyCode location:location button:button];
    if (self != nil) {
        _modifierFlags = (unsigned int)flags;
        _data.scrollWheel.deltaX = deltaX;
        _data.scrollWheel.deltaY = deltaY;
        objc_setAssociatedObject(self, &NSEventPreciseScrollingKey, @(precise),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}
- (NSEventType)type { return (NSEventType)_type; }
- (long long)clickCount
{
    switch ((NSEventType)_type) {
        case NSEventTypeLeftMouseDown:
        case NSEventTypeLeftMouseUp:
        case NSEventTypeLeftMouseDragged:
        case NSEventTypeRightMouseDown:
        case NSEventTypeRightMouseUp:
        case NSEventTypeRightMouseDragged:
        case NSEventTypeOtherMouseDown:
        case NSEventTypeOtherMouseUp:
        case NSEventTypeOtherMouseDragged:
            return (long long)_data.mouse.clickCount;
        default:
            return 0;
    }
}
- (unsigned short)keyCode { return _data.key.keyCode; }
- (NSString *)characters
{
    return _data.key.keys != nil ? _data.key.keys :
        objc_getAssociatedObject(self, &NSEventCharactersKey);
}
- (NSString *)charactersIgnoringModifiers
{
    return _data.key.unmodKeys != nil ? _data.key.unmodKeys :
        objc_getAssociatedObject(self, &NSEventUnmodifiedCharactersKey);
}
- (signed char)isARepeat { return _data.key.isARepeat; }
- (void)pearsSetCharacters:(NSString *)characters
    charactersIgnoringModifiers:(NSString *)unmodified isARepeat:(BOOL)isARepeat
{
    objc_setAssociatedObject(self, &NSEventCharactersKey, [characters copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &NSEventUnmodifiedCharactersKey, [unmodified copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _data.key.isARepeat = isARepeat ? 1 : 0;
}
- (NSPoint)locationInWindow { return _location; }
- (NSInteger)buttonNumber { return _data.mouse.buttonNumber; }
- (NSWindow *)window
{
    return _window;
}
- (long long)windowNumber
{
    return _windowNumber;
}
- (long long)eventNumber
{
    switch ((NSEventType)_type) {
        case NSEventTypeLeftMouseDown:
        case NSEventTypeLeftMouseUp:
        case NSEventTypeLeftMouseDragged:
        case NSEventTypeRightMouseDown:
        case NSEventTypeRightMouseUp:
        case NSEventTypeRightMouseDragged:
        case NSEventTypeOtherMouseDown:
        case NSEventTypeOtherMouseUp:
        case NSEventTypeOtherMouseDragged:
        case NSEventTypeMouseEntered:
        case NSEventTypeMouseExited:
            return _data.tracking.eventNumber;
        default:
            return 0;
    }
}
- (void)pearsSetWindow:(NSWindow *)window
{
    _window = window;
}
- (NSEventModifierFlags)modifierFlags
{
    return _modifierFlags;
}
- (double)scrollingDeltaX
{
    return _data.scrollWheel.deltaX;
}
- (double)scrollingDeltaY
{
    return _data.scrollWheel.deltaY;
}
- (signed char)hasPreciseScrollingDeltas
{
    return [objc_getAssociatedObject(self, &NSEventPreciseScrollingKey) boolValue];
}
- (NSEventPhase)phase
{
    return [objc_getAssociatedObject(self, &NSEventScrollPhaseKey) unsignedLongLongValue];
}
- (NSEventPhase)momentumPhase
{
    return [objc_getAssociatedObject(self, &NSEventMomentumPhaseKey) unsignedLongLongValue];
}
- (long long)trackingNumber { return _data.tracking.trackingNumber; }
- (void *)userData { return _data.tracking.userData; }
- (double)timestamp { return _timestamp; }
+ (NSEvent *)enterExitEventWithType:(NSEventType)type location:(NSPoint)location
                      modifierFlags:(NSEventModifierFlags)flags timestamp:(double)timestamp
                       windowNumber:(long long)windowNumber context:(NSGraphicsContext *)context
                        eventNumber:(long long)eventNumber trackingNumber:(long long)trackingNumber
                           userData:(void *)userData
{
    if (type != NSEventTypeMouseEntered && type != NSEventTypeMouseExited)
        return nil;
    NSEvent *event = [[self alloc] init];
    if (event == nil)
        return nil;
    event->_type = type;
    event->_location = location;
    event->_modifierFlags = (unsigned int)flags;
    event->_timestamp = timestamp;
    event->_windowNumber = windowNumber;
    event->_context = context;
    event->_data.tracking.eventNumber = (int)eventNumber;
    event->_data.tracking.trackingNumber = trackingNumber;
    event->_data.tracking.userData = userData;
    return event;
}
- (void)pearsSetPhase:(NSEventPhase)phase momentumPhase:(NSEventPhase)momentumPhase
{
    objc_setAssociatedObject(self, &NSEventScrollPhaseKey, @(phase),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &NSEventMomentumPhaseKey, @(momentumPhase),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
@end
