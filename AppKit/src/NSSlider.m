// SPDX-License-Identifier: MIT
#import <AppKit/NSSlider.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char PearsSliderStorageKey;

static NSMutableDictionary *PearsSliderStorage(NSSlider *slider, BOOL create)
{
    NSMutableDictionary *storage = objc_getAssociatedObject(slider, &PearsSliderStorageKey);
    if (storage == nil && create) {
        storage = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(slider, &PearsSliderStorageKey, storage,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return storage;
}

@implementation NSSlider

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    return self;
}

- (id)delegate
{
    return _delegate;
}

- (void)setDelegate:(id)delegate
{
    _delegate = delegate;
}

- (double)value
{
    return [PearsSliderStorage(self, NO)[@"value"] doubleValue];
}

- (void)setValue:(double)value
{
    double minimum = self.minimumValue;
    double maximum = self.maximumValue;
    if (value < minimum)
        value = minimum;
    if (value > maximum)
        value = maximum;
    PearsSliderStorage(self, YES)[@"value"] = @(value);
}

- (double)minimumValue
{
    return [PearsSliderStorage(self, NO)[@"minimumValue"] doubleValue];
}

- (void)setMinimumValue:(double)value
{
    PearsSliderStorage(self, YES)[@"minimumValue"] = @(value);
    if (self.value < value)
        self.value = value;
}

- (double)maximumValue
{
    // Keep the range useful even before callers explicitly configure it.
    id value = PearsSliderStorage(self, NO)[@"maximumValue"];
    return value == nil ? 1.0 : [value doubleValue];
}

- (void)setMaximumValue:(double)value
{
    PearsSliderStorage(self, YES)[@"maximumValue"] = @(value);
    if (self.value > value)
        self.value = value;
}

- (double)incrementValue
{
    id value = PearsSliderStorage(self, NO)[@"incrementValue"];
    return value == nil ? 0.0 : [value doubleValue];
}

- (void)setIncrementValue:(double)value
{
    PearsSliderStorage(self, YES)[@"incrementValue"] = @(value);
}

- (BOOL)isVertical
{
    return [PearsSliderStorage(self, NO)[@"vertical"] boolValue];
}

- (void)setVertical:(BOOL)value
{
    PearsSliderStorage(self, YES)[@"vertical"] = @(value);
}

- (unsigned long long)sliderType
{
    return [PearsSliderStorage(self, NO)[@"sliderType"] unsignedLongLongValue];
}

- (void)setSliderType:(unsigned long long)value
{
    PearsSliderStorage(self, YES)[@"sliderType"] = @(value);
}

@end
