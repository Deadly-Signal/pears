// SPDX-License-Identifier: MIT
#import <AppKit/NSProgressIndicatorConfiguration.h>
#import <AppKit/NSProgressIndicator.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#import <math.h>

static char NSProgressConfigurationMinimumKey;
static char NSProgressConfigurationMaximumKey;
static char NSProgressConfigurationDurationKey;
static char NSProgressConfigurationDisplayedKey;

@implementation NSProgressIndicatorConfiguration
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)init
{
    self = [super init];
    if (self) {
        _progress = 0.0;
        _controlSize = 0;
        _style = NSProgressIndicatorBarStyle;
        _backgroundEmphasized = 0;
        objc_setAssociatedObject(self, &NSProgressConfigurationMaximumKey, @1.0,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}
- (double)progress { return _progress; }
- (void)setProgress:(double)value { if (isfinite(value)) _progress = fmin(1.0, fmax(0.0, value)); }
- (unsigned long long)controlSize { return _controlSize; }
- (void)setControlSize:(unsigned long long)value { _controlSize = value; }
- (unsigned long long)style { return _style; }
- (void)setStyle:(unsigned long long)value { _style = value; }
- (BOOL)usesThreadedAnimation { return _usesThreadedAnimation; }
- (void)setUsesThreadedAnimation:(BOOL)value { _usesThreadedAnimation = value != NO; }
- (BOOL)isIndeterminate { return _indeterminate; }
- (void)setIndeterminate:(BOOL)value { _indeterminate = value != NO; }
- (BOOL)isBackgroundEmphasized { return _backgroundEmphasized; }
- (void)setBackgroundEmphasized:(BOOL)value { _backgroundEmphasized = value != NO; }
- (NSColor *)roundDeterminateColor { return _roundDeterminateColor; }
- (void)setRoundDeterminateColor:(NSColor *)color
{
    _roundDeterminateColor = color;
}
- (double)minValue
{ return [objc_getAssociatedObject(self, &NSProgressConfigurationMinimumKey) doubleValue]; }
- (void)setMinValue:(double)value
{
    if (!isfinite(value)) return;
    objc_setAssociatedObject(self, &NSProgressConfigurationMinimumKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (double)maxValue
{
    NSNumber *value = objc_getAssociatedObject(self, &NSProgressConfigurationMaximumKey);
    return value == nil ? 1.0 : value.doubleValue;
}
- (void)setMaxValue:(double)value
{
    if (isfinite(value))
        objc_setAssociatedObject(self, &NSProgressConfigurationMaximumKey, @(value),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (double)value { return self.minValue + self.progress * (self.maxValue - self.minValue); }
- (void)setValue:(double)value
{
    double range = self.maxValue - self.minValue;
    self.progress = range > 0.0 ? (value - self.minValue) / range : 0.0;
}
- (double)estimatedDuration
{ return [objc_getAssociatedObject(self, &NSProgressConfigurationDurationKey) doubleValue]; }
- (void)setEstimatedDuration:(double)value
{
    if (isfinite(value))
        objc_setAssociatedObject(self, &NSProgressConfigurationDurationKey, @(value),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (BOOL)isDisplayedWhenStopped
{ return [objc_getAssociatedObject(self, &NSProgressConfigurationDisplayedKey) boolValue]; }
- (void)setDisplayedWhenStopped:(BOOL)value
{ objc_setAssociatedObject(self, &NSProgressConfigurationDisplayedKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (unsigned long long)barStyle { return self.style; }
- (void)setBarStyle:(unsigned long long)value { self.style = value; }
- (BOOL)isSpinning { return self.indeterminate; }
- (void)setSpinning:(BOOL)value { self.indeterminate = value; }
- (id)copyWithZone:(NSZone *)zone
{
    NSProgressIndicatorConfiguration *copy = [[[self class] allocWithZone:zone] init];
    copy->_usesThreadedAnimation = _usesThreadedAnimation;
    copy->_indeterminate = _indeterminate;
    copy->_backgroundEmphasized = _backgroundEmphasized;
    copy->_progress = _progress;
    copy->_controlSize = _controlSize;
    copy->_style = _style;
    copy.roundDeterminateColor = _roundDeterminateColor;
    copy.minValue = self.minValue;
    copy.maxValue = self.maxValue;
    copy.estimatedDuration = self.estimatedDuration;
    copy.displayedWhenStopped = self.displayedWhenStopped;
    return copy;
}
- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeDouble:_progress forKey:@"progress"];
    [coder encodeInteger:(NSInteger)_controlSize forKey:@"controlSize"];
    [coder encodeInteger:(NSInteger)_style forKey:@"style"];
    [coder encodeBool:_usesThreadedAnimation forKey:@"usesThreadedAnimation"];
    [coder encodeBool:_indeterminate forKey:@"indeterminate"];
    [coder encodeBool:_backgroundEmphasized forKey:@"backgroundEmphasized"];
    [coder encodeObject:_roundDeterminateColor forKey:@"roundDeterminateColor"];
    [coder encodeDouble:self.minValue forKey:@"minValue"];
    [coder encodeDouble:self.maxValue forKey:@"maxValue"];
    [coder encodeDouble:self.estimatedDuration forKey:@"estimatedDuration"];
    [coder encodeBool:self.displayedWhenStopped forKey:@"displayedWhenStopped"];
}
- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [self init];
    if (self) {
        _progress = [coder decodeDoubleForKey:@"progress"];
        _controlSize = (unsigned long long)[coder decodeIntegerForKey:@"controlSize"];
        _style = (unsigned long long)[coder decodeIntegerForKey:@"style"];
        _usesThreadedAnimation = [coder decodeBoolForKey:@"usesThreadedAnimation"];
        _indeterminate = [coder decodeBoolForKey:@"indeterminate"];
        _backgroundEmphasized = [coder decodeBoolForKey:@"backgroundEmphasized"];
        self.roundDeterminateColor = [coder decodeObjectForKey:@"roundDeterminateColor"];
        self.minValue = [coder decodeDoubleForKey:@"minValue"];
        self.maxValue = [coder decodeDoubleForKey:@"maxValue"];
        self.estimatedDuration = [coder decodeDoubleForKey:@"estimatedDuration"];
        self.displayedWhenStopped = [coder decodeBoolForKey:@"displayedWhenStopped"];
    }
    return self;
}
@end
