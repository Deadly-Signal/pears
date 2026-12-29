// SPDX-License-Identifier: MIT
#import <AppKit/NSEvent.h>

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
- (NSEventType)type { return _type; }
- (unsigned short)keyCode { return _keyCode; }
- (NSPoint)locationInWindow { return _locationInWindow; }
- (NSInteger)buttonNumber { return _buttonNumber; }
@end
