// SPDX-License-Identifier: MIT
#import <AppKit/NSStepperCell.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#import <math.h>

@implementation NSStepperCell

- (instancetype)init
{
    self = [super initTextCell:@""];
    if (self != nil) {
        _minValue = 0.0;
        _maxValue = 59.0;
        _increment = 1.0;
        _stFlags.autorepeat = 1;
    }
    return self;
}
- (double)minValue { return _minValue; }
- (void)setMinValue:(double)value
{
    _minValue = isfinite(value) ? value : 0.0;
    if (_maxValue < _minValue) _maxValue = _minValue;
    [self setDoubleValue:_value];
}
- (double)maxValue { return _maxValue; }
- (void)setMaxValue:(double)value
{
    _maxValue = isfinite(value) ? value : _minValue;
    if (_maxValue < _minValue) _minValue = _maxValue;
    [self setDoubleValue:_value];
}
- (double)increment { return _increment; }
- (void)setIncrement:(double)value
{
    _increment = isfinite(value) && value > 0.0 ? value : 1.0;
}
- (signed char)valueWraps { return _stFlags.valueWraps; }
- (void)setValueWraps:(signed char)value { _stFlags.valueWraps = value != 0; }
- (signed char)autorepeat { return _stFlags.autorepeat; }
- (void)setAutorepeat:(signed char)value { _stFlags.autorepeat = value != 0; }
- (double)doubleValue { return _value; }
- (void)setDoubleValue:(double)value
{
    if (!isfinite(value)) value = _minValue;
    if (_stFlags.valueWraps) {
        double range = _maxValue - _minValue + _increment;
        if (range > 0.0 && value > _maxValue)
            value = _minValue + fmod(value - _minValue, range);
        else if (range > 0.0 && value < _minValue)
            value = _maxValue - fmod(_minValue - value - _increment, range);
    } else {
        value = fmin(_maxValue, fmax(_minValue, value));
    }
    _value = value;
    [super setDoubleValue:value];
}
- (void)_doSingleStep:(signed char)step inView:(id)view
{
    (void)view;
    [self setDoubleValue:_value + (step ? _increment : -_increment)];
    [self sendAction];
}
- (NSSize)cellSizeForBounds:(NSRect)bounds
{
    (void)bounds;
    return NSMakeSize(19.0, 27.0);
}
- (void)drawInteriorWithFrame:(NSRect)frame inView:(id)view
{
    (void)view;
    [[NSColor grayColor] setFill];
    NSRectFill(frame);
    [[NSColor grayColor] setFill];
    NSRectFill(NSMakeRect(frame.origin.x, NSMidY(frame) - 0.5, frame.size.width, 1.0));
    [[NSColor controlTextColor] setFill];
    CGFloat centerX = NSMidX(frame);
    CGFloat topY = NSMinY(frame) + frame.size.height * 0.27;
    CGFloat bottomY = NSMinY(frame) + frame.size.height * 0.73;
    NSRectFill(NSMakeRect(centerX - 3.0, topY, 6.0, 1.0));
    NSRectFill(NSMakeRect(centerX - 2.0, topY - 1.0, 4.0, 1.0));
    NSRectFill(NSMakeRect(centerX - 1.0, topY - 2.0, 2.0, 1.0));
    NSRectFill(NSMakeRect(centerX - 3.0, bottomY, 6.0, 1.0));
    NSRectFill(NSMakeRect(centerX - 2.0, bottomY + 1.0, 4.0, 1.0));
    NSRectFill(NSMakeRect(centerX - 1.0, bottomY + 2.0, 2.0, 1.0));
}
- (id)accessibilityRole { return @"AXIncrementor"; }
- (id)accessibilityRoleAttribute { return @"AXIncrementor"; }
- (id)accessibilityValue { return @([self doubleValue]); }
- (id)accessibilityValueAttribute { return [self accessibilityValue]; }
- (id)accessibilityMinValueAttribute { return @([self minValue]); }
- (id)accessibilityMaxValueAttribute { return @([self maxValue]); }
- (id)accessibilityActionNames { return @[@"AXIncrement", @"AXDecrement"]; }
- (BOOL)accessibilityPerformAction:(NSString *)action
{
    if (![self isEnabled]) return NO;
    double oldValue = self.doubleValue;
    if ([action isEqualToString:@"AXIncrement"])
        [self setDoubleValue:oldValue + self.increment];
    else if ([action isEqualToString:@"AXDecrement"])
        [self setDoubleValue:oldValue - self.increment];
    else
        return NO;
    return self.doubleValue != oldValue;
}

@end
