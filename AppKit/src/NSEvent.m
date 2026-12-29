// SPDX-License-Identifier: MIT
#import <AppKit/NSEvent.h>

@implementation NSEvent {
    NSEventType _type;
    unsigned short _keyCode;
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
- (NSEventType)type { return _type; }
- (unsigned short)keyCode { return _keyCode; }
@end
