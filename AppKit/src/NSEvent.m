// SPDX-License-Identifier: MIT
#import <AppKit/NSEvent.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static NSMapTable *NSEventWindowAssociations;
static char NSEventModifierFlagsKey;
static char NSEventScrollingDeltaXKey;
static char NSEventScrollingDeltaYKey;
static char NSEventPreciseScrollingKey;

@implementation NSEvent {
    NSEventType _type;
    unsigned short _keyCode;
    NSPoint _locationInWindow;
    NSInteger _buttonNumber;
}
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
{
    self = [super init];
    if (self != nil) {
        _type = type;
        _keyCode = keyCode;
    }
    return self;
}
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button
{
    self = [self initPearsWithType:type keyCode:keyCode];
    if (self != nil) {
        _locationInWindow = location;
        _buttonNumber = button;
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
        objc_setAssociatedObject(self, &NSEventModifierFlagsKey, @(flags),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &NSEventScrollingDeltaXKey, @(deltaX),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &NSEventScrollingDeltaYKey, @(deltaY),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &NSEventPreciseScrollingKey, @(precise),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}
- (NSEventType)type { return _type; }
- (unsigned short)keyCode { return _keyCode; }
- (NSPoint)locationInWindow { return _locationInWindow; }
- (NSInteger)buttonNumber { return _buttonNumber; }
- (NSWindow *)window
{
    @synchronized ([NSEvent class]) {
        if (NSEventWindowAssociations == nil)
            NSEventWindowAssociations = [NSMapTable weakToWeakObjectsMapTable];
        return [NSEventWindowAssociations objectForKey:self];
    }
}
- (void)pearsSetWindow:(NSWindow *)window
{
    @synchronized ([NSEvent class]) {
        if (NSEventWindowAssociations == nil)
            NSEventWindowAssociations = [NSMapTable weakToWeakObjectsMapTable];
        if (window == nil)
            [NSEventWindowAssociations removeObjectForKey:self];
        else
            [NSEventWindowAssociations setObject:window forKey:self];
    }
}
- (NSEventModifierFlags)modifierFlags
{
    return [objc_getAssociatedObject(self, &NSEventModifierFlagsKey) unsignedIntegerValue];
}
- (double)scrollingDeltaX
{
    return [objc_getAssociatedObject(self, &NSEventScrollingDeltaXKey) doubleValue];
}
- (double)scrollingDeltaY
{
    return [objc_getAssociatedObject(self, &NSEventScrollingDeltaYKey) doubleValue];
}
- (signed char)hasPreciseScrollingDeltas
{
    return [objc_getAssociatedObject(self, &NSEventPreciseScrollingKey) boolValue];
}
@end
