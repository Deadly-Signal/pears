// SPDX-License-Identifier: MIT
#import <AppKit/NSEvent.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <CoreGraphics/CGEvent.h>
#import <objc/runtime.h>
#include <math.h>
#include <limits.h>
#include <stdint.h>

static char NSEventPreciseScrollingKey;
static char NSEventScrollPhaseKey;
static char NSEventMomentumPhaseKey;
static char NSEventCharactersKey;
static char NSEventUnmodifiedCharactersKey;
static char NSEventWindowNumberKey;
static char NSEventEventRefKey;
static char NSEventPressureKey;
static char NSEventDirectionInvertedKey;
static char NSEventCoalescingCountKey;
static char NSEventGestureDeltaXKey;
static char NSEventGestureDeltaYKey;
static char NSEventGestureDeltaZKey;
static char NSEventEventData1Key;
static char NSEventEventData2Key;

static BOOL NSEventIsMouseType(NSEventType type)
{
    return type == NSEventTypeLeftMouseDown || type == NSEventTypeLeftMouseUp ||
        type == NSEventTypeLeftMouseDragged || type == NSEventTypeRightMouseDown ||
        type == NSEventTypeRightMouseUp || type == NSEventTypeRightMouseDragged ||
        type == NSEventTypeOtherMouseDown || type == NSEventTypeOtherMouseUp ||
        type == NSEventTypeOtherMouseDragged || type == NSEventTypeMouseMoved;
}

static int NSEventIntValue(long long value)
{
    if (value > INT_MAX)
        return INT_MAX;
    if (value < INT_MIN)
        return INT_MIN;
    return (int)value;
}

static short NSEventShortValue(long long value)
{
    if (value > SHRT_MAX)
        return SHRT_MAX;
    if (value < SHRT_MIN)
        return SHRT_MIN;
    return (short)value;
}

static double NSEventFiniteValue(double value)
{
    return isfinite(value) ? value : 0.0;
}

static int NSEventRoundedIntValue(double value, double scale)
{
    double scaled = NSEventFiniteValue(value) * scale;
    if (!isfinite(scaled) || scaled >= (double)INT_MAX)
        return scaled < 0.0 ? INT_MIN : INT_MAX;
    if (scaled <= (double)INT_MIN)
        return INT_MIN;
    return (int)llround(scaled);
}

static NSEventType NSEventTypeForCGEvent(CGEventType type)
{
    switch (type) {
        case kCGEventLeftMouseDown: return NSEventTypeLeftMouseDown;
        case kCGEventLeftMouseUp: return NSEventTypeLeftMouseUp;
        case kCGEventRightMouseDown: return NSEventTypeRightMouseDown;
        case kCGEventRightMouseUp: return NSEventTypeRightMouseUp;
        case kCGEventMouseMoved: return NSEventTypeMouseMoved;
        case kCGEventLeftMouseDragged: return NSEventTypeLeftMouseDragged;
        case kCGEventRightMouseDragged: return NSEventTypeRightMouseDragged;
        case kCGEventKeyDown: return NSEventTypeKeyDown;
        case kCGEventKeyUp: return NSEventTypeKeyUp;
        case kCGEventFlagsChanged: return NSEventTypeFlagsChanged;
        case kCGEventScrollWheel: return NSEventTypeScrollWheel;
        case kCGEventOtherMouseDown: return NSEventTypeOtherMouseDown;
        case kCGEventOtherMouseUp: return NSEventTypeOtherMouseUp;
        case kCGEventOtherMouseDragged: return NSEventTypeOtherMouseDragged;
        case kCGEventTabletPointer: return NSEventTypeTabletPoint;
        case kCGEventTabletProximity: return NSEventTypeTabletProximity;
        default: return (NSEventType)NSUIntegerMax;
    }
}

static NSEventPhase NSEventPhaseFromCGField(uint64_t value)
{
    const uint64_t valid = NSEventPhaseBegan | NSEventPhaseStationary |
        NSEventPhaseChanged | NSEventPhaseEnded | NSEventPhaseCancelled |
        NSEventPhaseMayBegin;
    return (NSEventPhase)(value & valid);
}

static BOOL NSEventIsValidType(NSEventType type)
{
    switch (type) {
        case NSEventTypeLeftMouseDown: case NSEventTypeLeftMouseUp:
        case NSEventTypeRightMouseDown: case NSEventTypeRightMouseUp:
        case NSEventTypeMouseMoved: case NSEventTypeLeftMouseDragged:
        case NSEventTypeRightMouseDragged: case NSEventTypeMouseEntered:
        case NSEventTypeMouseExited: case NSEventTypeKeyDown:
        case NSEventTypeKeyUp: case NSEventTypeFlagsChanged:
        case NSEventTypeAppKitDefined: case NSEventTypeSystemDefined:
        case NSEventTypeApplicationDefined: case NSEventTypePeriodic:
        case NSEventTypeCursorUpdate:
        case NSEventTypeRotate: case NSEventTypeBeginGesture:
        case NSEventTypeEndGesture: case NSEventTypeScrollWheel:
        case NSEventTypeOtherMouseDown: case NSEventTypeOtherMouseUp:
        case NSEventTypeOtherMouseDragged: case NSEventTypeMagnify:
        case NSEventTypeSwipe:
        case NSEventTypePressure:
        case NSEventTypeTabletPoint:
        case NSEventTypeTabletProximity:
            return YES;
        default:
            return NO;
    }
}

static BOOL NSEventIsOtherFactoryType(NSEventType type)
{
    switch (type) {
        case NSEventTypeAppKitDefined:
        case NSEventTypeSystemDefined:
        case NSEventTypeApplicationDefined:
        case NSEventTypePeriodic:
        case NSEventTypeCursorUpdate:
            return YES;
        case NSEventTypeMagnify:
        case NSEventTypeRotate:
        case NSEventTypeSwipe:
        case NSEventTypeBeginGesture:
        case NSEventTypeEndGesture:
        case NSEventTypePressure:
        case NSEventTypeTabletPoint:
        case NSEventTypeTabletProximity:
            return YES;
        default:
            // Unsupported event families must not be constructed without a
            // payload representation.
            return NO;
    }
}

@implementation NSEvent {
}
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
{
    if (!NSEventIsValidType(type))
        return nil;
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
        _data.mouse.buttonNumber = NSEventShortValue(button);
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
    return _windowNumber != 0 ? _windowNumber :
        [objc_getAssociatedObject(self, &NSEventWindowNumberKey) longLongValue];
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
- (NSGraphicsContext *)context
{
    return _context;
}
- (double)scrollingDeltaX
{
    return (NSEventType)_type == NSEventTypeScrollWheel ?
        _data.scrollWheel.deltaX : 0.0;
}
- (double)scrollingDeltaY
{
    return (NSEventType)_type == NSEventTypeScrollWheel ?
        _data.scrollWheel.deltaY : 0.0;
}
- (double)deltaX
{
    if (NSEventIsMouseType((NSEventType)_type))
        return _data.mouse.deltaX;
    if ((NSEventType)_type == NSEventTypeScrollWheel)
        return _data.scrollWheel.deltaX;
    return [objc_getAssociatedObject(self, &NSEventGestureDeltaXKey) doubleValue];
}
- (double)deltaY
{
    if (NSEventIsMouseType((NSEventType)_type))
        return _data.mouse.deltaY;
    if ((NSEventType)_type == NSEventTypeScrollWheel)
        return _data.scrollWheel.deltaY;
    return [objc_getAssociatedObject(self, &NSEventGestureDeltaYKey) doubleValue];
}
- (double)deltaZ
{
    if ((NSEventType)_type == NSEventTypeScrollWheel)
        return _data.scrollWheel.deltaZ;
    return [objc_getAssociatedObject(self, &NSEventGestureDeltaZKey) doubleValue];
}
- (float)pressure
{
    return [objc_getAssociatedObject(self, &NSEventPressureKey) floatValue];
}
- (signed char)isDirectionInvertedFromDevice
{
    return [objc_getAssociatedObject(self, &NSEventDirectionInvertedKey) boolValue];
}
- (const void *)eventRef
{
    return _eventRef != NULL ? _eventRef :
        (__bridge const void *)objc_getAssociatedObject(self, &NSEventEventRefKey);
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
    event->_data.tracking.eventNumber = NSEventIntValue(eventNumber);
    event->_data.tracking.trackingNumber = trackingNumber;
    event->_data.tracking.userData = userData;
    return event;
}
- (void)pearsSetTransport:(NSPoint)location flags:(NSEventModifierFlags)flags
                 timestamp:(double)timestamp windowNumber:(long long)windowNumber
                   context:(NSGraphicsContext *)context
{
    _location = location;
    _modifierFlags = (unsigned int)flags;
    _timestamp = timestamp;
    _windowNumber = windowNumber;
    _context = context;
    objc_setAssociatedObject(self, &NSEventWindowNumberKey, @(windowNumber),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
+ (NSEvent *)keyEventWithType:(NSEventType)type location:(NSPoint)location
                modifierFlags:(NSEventModifierFlags)flags timestamp:(double)timestamp
                 windowNumber:(long long)windowNumber context:(NSGraphicsContext *)context
                   characters:(NSString *)characters
    charactersIgnoringModifiers:(NSString *)unmodified isARepeat:(signed char)isARepeat
                      keyCode:(unsigned short)keyCode
{
    if (type != NSEventTypeKeyDown && type != NSEventTypeKeyUp)
        return nil;
    NSEvent *event = [[self alloc] initPearsWithType:type keyCode:keyCode];
    [event pearsSetTransport:location flags:flags timestamp:timestamp
                 windowNumber:windowNumber context:context];
    [event pearsSetCharacters:characters charactersIgnoringModifiers:unmodified
                    isARepeat:isARepeat != 0];
    return event;
}
+ (NSEvent *)mouseEventWithType:(NSEventType)type location:(NSPoint)location
                  modifierFlags:(NSEventModifierFlags)flags timestamp:(double)timestamp
                   windowNumber:(long long)windowNumber context:(NSGraphicsContext *)context
                    eventNumber:(long long)eventNumber clickCount:(long long)clickCount
                       pressure:(float)pressure
{
    if (!NSEventIsMouseType(type) || type == NSEventTypeMouseMoved)
        return nil;
    NSEvent *event = [[self alloc] initPearsWithType:type keyCode:0 location:location button:0];
    if (event == nil)
        return nil;
    [event pearsSetTransport:location flags:flags timestamp:timestamp
                 windowNumber:windowNumber context:context];
    event->_data.mouse.eventNumber = NSEventIntValue(eventNumber);
    event->_data.mouse.clickCount = NSEventIntValue(clickCount);
    float boundedPressure = isfinite(pressure) ? fminf(1.0f, fmaxf(0.0f, pressure)) : 0.0f;
    event->_data.mouse.pressure = boundedPressure;
    objc_setAssociatedObject(event, &NSEventPressureKey, @(boundedPressure),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return event;
}
+ (NSEvent *)otherEventWithType:(NSEventType)type location:(NSPoint)location
                   modifierFlags:(NSEventModifierFlags)flags timestamp:(double)timestamp
                    windowNumber:(long long)windowNumber context:(NSGraphicsContext *)context
                         subtype:(short)subtype data1:(long long)data1 data2:(long long)data2
{
    if (!NSEventIsOtherFactoryType(type))
        return nil;
    NSEvent *event = [[self alloc] init];
    if (event == nil) return nil;
    event->_type = type;
    [event pearsSetTransport:location flags:flags timestamp:timestamp
                 windowNumber:windowNumber context:context];
    event->_data.misc.subtype = subtype;
    event->_data.misc.data1 = data1;
    event->_data.misc.data2 = data2;
    if (type == NSEventTypeMagnify)
        objc_setAssociatedObject(event, &NSEventGestureDeltaXKey,
            @((double)(int32_t)(uint32_t)data1 / 100.0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (type == NSEventTypeRotate)
        objc_setAssociatedObject(event, &NSEventGestureDeltaXKey,
            @((double)data1 / 10.0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (type == NSEventTypeSwipe) {
        objc_setAssociatedObject(event, &NSEventGestureDeltaXKey,
            @((double)(int32_t)(uint32_t)data1 / 65536.0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(event, &NSEventGestureDeltaYKey,
            @((double)(int32_t)(uint32_t)data2 / 65536.0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (type == NSEventTypeMagnify || type == NSEventTypeRotate ||
        type == NSEventTypeSwipe || type == NSEventTypeBeginGesture ||
        type == NSEventTypeEndGesture || type == NSEventTypePressure ||
        type == NSEventTypeTabletPoint || type == NSEventTypeTabletProximity) {
        objc_setAssociatedObject(event, &NSEventEventData1Key, @(data1),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(event, &NSEventEventData2Key, @(data2),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (type == NSEventTypePressure)
        objc_setAssociatedObject(event, &NSEventPressureKey,
            @(fminf(1.0f, fmaxf(0.0f, (float)(uint16_t)data1 / 65535.0f))),
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return event;
}
+ (NSEvent *)gestureEventWithType:(NSEventType)type location:(NSPoint)location
                    modifierFlags:(NSEventModifierFlags)flags timestamp:(double)timestamp
                     windowNumber:(long long)windowNumber context:(NSGraphicsContext *)context
                          subtype:(short)subtype deltaX:(double)deltaX deltaY:(double)deltaY
                           deltaZ:(double)deltaZ phase:(NSEventPhase)phase
{
    if (type != NSEventTypeMagnify && type != NSEventTypeRotate &&
        type != NSEventTypeSwipe && type != NSEventTypeBeginGesture &&
        type != NSEventTypeEndGesture)
        return nil;
    NSEvent *event = [[self alloc] init];
    if (event == nil)
        return nil;
    event->_type = type;
    [event pearsSetTransport:location flags:flags timestamp:timestamp
                 windowNumber:windowNumber context:context];
    event->_data.miscGesture.subtype = subtype;
    objc_setAssociatedObject(event, &NSEventGestureDeltaXKey, @(deltaX),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(event, &NSEventGestureDeltaYKey, @(deltaY),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(event, &NSEventGestureDeltaZKey, @(deltaZ),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [event pearsSetPhase:phase momentumPhase:NSEventPhaseNone];
    return event;
}
- (short)subtype
{
    if (NSEventIsMouseType((NSEventType)_type))
        return (short)_data.mouse.subtype;
    if ((NSEventType)_type == NSEventTypeScrollWheel)
        return _data.scrollWheel.subtype;
    if ((NSEventType)_type == NSEventTypeMagnify ||
        (NSEventType)_type == NSEventTypeRotate ||
        (NSEventType)_type == NSEventTypeSwipe ||
        (NSEventType)_type == NSEventTypePressure)
        return (short)_data.miscGesture.subtype;
    return (short)_data.misc.subtype;
}
- (long long)data1
{
    NSEventType type = (NSEventType)_type;
    if (type == NSEventTypeMagnify || type == NSEventTypeRotate ||
        type == NSEventTypeSwipe || type == NSEventTypeBeginGesture ||
        type == NSEventTypeEndGesture || type == NSEventTypePressure ||
        type == NSEventTypeTabletPoint || type == NSEventTypeTabletProximity)
        return [objc_getAssociatedObject(self, &NSEventEventData1Key) longLongValue];
    return _data.misc.data1;
}
- (long long)data2
{
    NSEventType type = (NSEventType)_type;
    if (type == NSEventTypeMagnify || type == NSEventTypeRotate ||
        type == NSEventTypeSwipe || type == NSEventTypeBeginGesture ||
        type == NSEventTypeEndGesture || type == NSEventTypePressure ||
        type == NSEventTypeTabletPoint || type == NSEventTypeTabletProximity)
        return [objc_getAssociatedObject(self, &NSEventEventData2Key) longLongValue];
    return _data.misc.data2;
}
- (double)magnification
{
    return (NSEventType)_type == NSEventTypeMagnify ? self.deltaX : 0.0;
}
- (float)rotation
{
    return (NSEventType)_type == NSEventTypeRotate ? (float)self.deltaX : 0.0f;
}
- (long long)absoluteX
{
    return (NSEventType)_type == NSEventTypeTabletPoint ? _data.tabletPointData[2] : 0;
}
- (long long)absoluteY
{
    return (NSEventType)_type == NSEventTypeTabletPoint ? _data.tabletPointData[3] : 0;
}
- (long long)absoluteZ
{
    return (NSEventType)_type == NSEventTypeTabletPoint ? _data.tabletPointData[4] : 0;
}
- (unsigned long long)buttonMask
{
    if ((NSEventType)_type == NSEventTypeTabletPoint)
        return (unsigned int)_data.tabletPointData[5];
    if (!NSEventIsMouseType((NSEventType)_type))
        return 0;
    NSInteger button = self.buttonNumber;
    return button >= 0 && button < 64 ? 1ULL << (unsigned int)button : 0;
}
- (NSPoint)tilt
{
    if ((NSEventType)_type != NSEventTypeTabletPoint)
        return NSZeroPoint;
    return NSMakePoint(_data.tabletPointData[7] / 100.0,
                       _data.tabletPointData[8] / 100.0);
}
- (float)tangentialPressure
{
    return (NSEventType)_type == NSEventTypeTabletPoint ?
        (float)_data.tabletPointData[13] / 65535.0f : 0.0f;
}
- (unsigned long long)vendorID
{
    return (NSEventType)_type == NSEventTypeTabletProximity ?
        (unsigned int)_data.tabletProximityData[0] : 0;
}
- (unsigned long long)tabletID
{
    return (NSEventType)_type == NSEventTypeTabletProximity ?
        (unsigned int)_data.tabletProximityData[1] : 0;
}
- (unsigned long long)pointingDeviceID
{
    return (NSEventType)_type == NSEventTypeTabletProximity ?
        (unsigned int)_data.tabletProximityData[2] : 0;
}
- (unsigned long long)systemTabletID
{
    return (NSEventType)_type == NSEventTypeTabletProximity ?
        (unsigned int)_data.tabletProximityData[4] : 0;
}
- (unsigned long long)vendorPointingDeviceType
{
    return (NSEventType)_type == NSEventTypeTabletProximity ?
        (unsigned int)_data.tabletProximityData[5] : 0;
}
- (unsigned long long)pointingDeviceSerialNumber
{
    return (NSEventType)_type == NSEventTypeTabletProximity ?
        (unsigned int)_data.tabletProximityData[6] : 0;
}
- (unsigned long long)uniqueID
{
    return (NSEventType)_type == NSEventTypeTabletProximity ?
        (unsigned int)_data.tabletProximityData[7] : 0;
}
- (unsigned long long)capabilityMask
{
    return (NSEventType)_type == NSEventTypeTabletProximity ?
        (unsigned int)_data.tabletProximityData[8] : 0;
}
- (unsigned long long)pointingDeviceType
{
    return (NSEventType)_type == NSEventTypeTabletProximity ?
        (unsigned int)_data.tabletProximityData[9] : 0;
}
- (signed char)isEnteringProximity
{
    return (NSEventType)_type == NSEventTypeTabletProximity &&
        _data.tabletProximityData[10] != 0;
}
- (signed char)isGesture
{
    switch ((NSEventType)_type) {
        case NSEventTypeMagnify: case NSEventTypeRotate: case NSEventTypeSwipe:
        case NSEventTypeBeginGesture: case NSEventTypeEndGesture:
        case NSEventTypePressure:
            return 1;
        default:
            return 0;
    }
}
- (struct __CGEvent *)CGEvent { return _cgEventRef; }
- (void)pearsSetPhase:(NSEventPhase)phase momentumPhase:(NSEventPhase)momentumPhase
{
    objc_setAssociatedObject(self, &NSEventScrollPhaseKey, @(NSEventPhaseFromCGField(phase)),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &NSEventMomentumPhaseKey,
                             @(NSEventPhaseFromCGField(momentumPhase)),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)pearsSetEventNumber:(long long)eventNumber clickCount:(long long)clickCount
            coalescingCount:(uint32_t)coalescingCount
{
    if (NSEventIsMouseType((NSEventType)_type)) {
        _data.mouse.eventNumber = NSEventIntValue(eventNumber);
        _data.mouse.clickCount = NSEventIntValue(clickCount);
    }
    objc_setAssociatedObject(self, &NSEventCoalescingCountKey, @(coalescingCount),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (instancetype)initWithEventRef:(const void *)eventRef
{
    if (eventRef == NULL)
        return nil;
    CGEventRef source = (CGEventRef)eventRef;
    NSEventType type = NSEventTypeForCGEvent(CGEventGetType(source));
    if (!NSEventIsValidType(type))
        return nil;
    CGEventRef copy = CGEventCreateCopy(source);
    if (copy == NULL)
        return nil;
    self = [super init];
    if (self == nil) {
        CFRelease(copy);
        return nil;
    }
    _type = type;
    _location = (NSPoint)CGEventGetLocation(copy);
    _modifierFlags = (unsigned int)CGEventGetFlags(copy);
    _timestamp = (double)CGEventGetTimestamp(copy) / 1000000000.0;
    // Keep the public reference valid for the lifetime of this event.
    _eventRef = (void *)copy;
    _cgEventRef = (struct __CGEvent *)copy;
    objc_setAssociatedObject(self, &NSEventEventRefKey, (__bridge id)copy,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    CFRelease(copy);

    if (type == NSEventTypeKeyDown || type == NSEventTypeKeyUp ||
        type == NSEventTypeFlagsChanged) {
        _data.key.keyCode = (unsigned short)CGEventGetIntegerValueField(
            copy, kCGKeyboardEventKeycode);
        _data.key.isARepeat = CGEventGetIntegerValueField(
            copy, kCGKeyboardEventAutorepeat) != 0;
        UniChar characters[64];
        UniCharCount length = 0;
        CGEventKeyboardGetUnicodeString(copy, 64, &length, characters);
        if (length > 64)
            length = 64;
        NSString *string = [[NSString alloc] initWithCharacters:characters
                                                         length:(NSUInteger)length];
        [self pearsSetCharacters:string charactersIgnoringModifiers:string
                       isARepeat:_data.key.isARepeat != 0];
    } else if (NSEventIsMouseType(type)) {
        _data.mouse.eventNumber = NSEventIntValue(CGEventGetIntegerValueField(
            copy, kCGMouseEventNumber));
        _data.mouse.clickCount = NSEventIntValue(CGEventGetIntegerValueField(
            copy, kCGMouseEventClickState));
        _data.mouse.buttonNumber = NSEventShortValue(CGEventGetIntegerValueField(
            copy, kCGMouseEventButtonNumber));
        _data.mouse.pressure = (float)fmin(1.0, fmax(0.0,
            NSEventFiniteValue(CGEventGetDoubleValueField(copy, kCGMouseEventPressure))));
        objc_setAssociatedObject(self, &NSEventPressureKey,
            @(_data.mouse.pressure), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    } else if (type == NSEventTypeScrollWheel) {
        _data.scrollWheel.deltaX = NSEventFiniteValue(CGEventGetDoubleValueField(
            copy, kCGScrollWheelEventPointDeltaAxis2));
        _data.scrollWheel.deltaY = NSEventFiniteValue(CGEventGetDoubleValueField(
            copy, kCGScrollWheelEventPointDeltaAxis1));
        _data.scrollWheel.deltaZ = NSEventFiniteValue(CGEventGetDoubleValueField(
            copy, kCGScrollWheelEventPointDeltaAxis3));
        int64_t continuous = CGEventGetIntegerValueField(
            copy, kCGScrollWheelEventIsContinuous);
        objc_setAssociatedObject(self, &NSEventPreciseScrollingKey,
            @(continuous != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        NSEventPhase phase = NSEventPhaseFromCGField(CGEventGetIntegerValueField(
            copy, kCGScrollWheelEventScrollPhase));
        NSEventPhase momentum = NSEventPhaseFromCGField(CGEventGetIntegerValueField(
            copy, kCGScrollWheelEventMomentumPhase));
        [self pearsSetPhase:phase momentumPhase:momentum];
    } else if (type == NSEventTypeTabletPoint || type == NSEventTypeTabletProximity) {
        /*
         * These SDK-defined fields are optional in practice: CGEvent returns
         * zero when a producer did not supply a field. Keep the common prefix
         * stable and preserve raw device values in the existing tablet union.
         */
        int *tabletPayload = type == NSEventTypeTabletPoint ?
            _data.tabletPointData : _data.tabletProximityData;
        if (type == NSEventTypeTabletPoint) {
            tabletPayload[0] = NSEventIntValue(CGEventGetIntegerValueField(
                copy, kCGMouseEventSubtype));
            tabletPayload[1] = NSEventIntValue(CGEventGetIntegerValueField(
                copy, kCGMouseEventButtonNumber));
            tabletPayload[2] = NSEventRoundedIntValue(_location.x, 1.0);
            tabletPayload[3] = NSEventRoundedIntValue(_location.y, 1.0);
            tabletPayload[4] = NSEventIntValue(CGEventGetIntegerValueField(
                copy, kCGTabletEventPointZ));
            tabletPayload[5] = NSEventIntValue(CGEventGetIntegerValueField(
                copy, kCGTabletEventPointButtons));
            double pressure = CGEventGetDoubleValueField(copy, kCGTabletEventPointPressure);
            double tiltX = CGEventGetDoubleValueField(copy, kCGTabletEventTiltX);
            double tiltY = CGEventGetDoubleValueField(copy, kCGTabletEventTiltY);
            tabletPayload[6] = NSEventRoundedIntValue(pressure, 65535.0);
            tabletPayload[7] = NSEventRoundedIntValue(tiltX, 100.0);
            tabletPayload[8] = NSEventRoundedIntValue(tiltY, 100.0);
            tabletPayload[9] = NSEventIntValue(CGEventGetIntegerValueField(
                copy, kCGTabletEventDeviceID));
            tabletPayload[10] = NSEventIntValue(CGEventGetIntegerValueField(
                copy, kCGTabletEventVendor1));
            tabletPayload[11] = NSEventIntValue(CGEventGetIntegerValueField(
                copy, kCGTabletEventVendor2));
            tabletPayload[12] = NSEventIntValue(CGEventGetIntegerValueField(
                copy, kCGTabletEventVendor3));
            objc_setAssociatedObject(self, &NSEventPressureKey,
                @(fmin(1.0, fmax(0.0, isfinite(pressure) ? pressure : 0.0))),
                OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        } else {
            tabletPayload[0] = (int)CGEventGetIntegerValueField(
                copy, kCGTabletProximityEventVendorID);
            tabletPayload[1] = (int)CGEventGetIntegerValueField(
                copy, kCGTabletProximityEventTabletID);
            tabletPayload[2] = (int)CGEventGetIntegerValueField(
                copy, kCGTabletProximityEventPointerID);
            tabletPayload[3] = (int)CGEventGetIntegerValueField(
                copy, kCGTabletProximityEventDeviceID);
            tabletPayload[4] = (int)CGEventGetIntegerValueField(
                copy, kCGTabletProximityEventSystemTabletID);
            tabletPayload[5] = (int)CGEventGetIntegerValueField(
                copy, kCGTabletProximityEventVendorPointerType);
            tabletPayload[6] = (int)CGEventGetIntegerValueField(
                copy, kCGTabletProximityEventVendorPointerSerialNumber);
            tabletPayload[7] = (int)CGEventGetIntegerValueField(
                copy, kCGTabletProximityEventVendorUniqueID);
            tabletPayload[8] = (int)CGEventGetIntegerValueField(
                copy, kCGTabletProximityEventCapabilityMask);
            tabletPayload[9] = (int)CGEventGetIntegerValueField(
                copy, kCGTabletProximityEventPointerType);
            tabletPayload[10] = (int)CGEventGetIntegerValueField(
                copy, kCGTabletProximityEventEnterProximity);
        }
        objc_setAssociatedObject(self, &NSEventEventData1Key,
                                 @(tabletPayload[0]), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &NSEventEventData2Key,
                                 @(tabletPayload[1]), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    } else {
        /*
         * CoreGraphics in this SDK exposes no gesture or pressure CGEventType
         * and no corresponding payload fields. Do not infer an AppKit event
         * from unrelated source metadata: callers can use gestureEventWithType:
         * or otherEventWithType: to construct the structured AppKit payload.
         */
        _cgEventRef = NULL;
        _eventRef = NULL;
        return nil;
    }
    return self;
}

+ (NSEvent *)eventWithEventRef:(const void *)eventRef
{
    return [[self alloc] initWithEventRef:eventRef];
}

+ (NSEvent *)eventWithCGEvent:(struct __CGEvent *)event
{
    return [self eventWithEventRef:event];
}
@end
