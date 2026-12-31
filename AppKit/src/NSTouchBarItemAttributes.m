// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarItemAttributes.h>
#import <Foundation/NSString.h>
@implementation NSTouchBarItemAttributes
- (instancetype)init { if ((self = [super init])) _alphaValue = 1.0; return self; }
- (NSRect)frame { return _frame; }
- (void)setFrame:(NSRect)value { _frame = value; }
- (double)reservedWidth { return _reservedWidth; }
- (void)setReservedWidth:(double)value { _reservedWidth = value; }
- (double)alphaValue { return _alphaValue; }
- (void)setAlphaValue:(double)value { _alphaValue = value; }
- (double)zPosition { return _zPosition; }
- (void)setZPosition:(double)value { _zPosition = value; }
- (NSString *)description { return [NSString stringWithFormat:@"<%@: frame=%@ reservedWidth=%g alpha=%g z=%g>", NSStringFromClass([self class]), NSStringFromRect(_frame), _reservedWidth, _alphaValue, _zPosition]; }
@end
