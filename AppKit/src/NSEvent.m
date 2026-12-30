// SPDX-License-Identifier: MIT
#import <AppKit/NSEvent.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char NSEventPreciseScrollingKey;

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
- (long long)clickCount { return (long long)_data.mouse.clickCount; }
- (unsigned short)keyCode { return _data.key.keyCode; }
- (NSPoint)locationInWindow { return _location; }
- (NSInteger)buttonNumber { return _data.mouse.buttonNumber; }
- (NSWindow *)window
{
    return _window;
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
@end
