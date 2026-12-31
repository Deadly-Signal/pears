// SPDX-License-Identifier: MIT
#import <AppKit/NSStepperTouchBarItem.h>
#import <AppKit/NSView.h>
#import <objc/runtime.h>
#import <Foundation/NSNumber.h>
#import <math.h>

@interface _NSStepperTouchBarFallbackView : NSView
@end
@implementation _NSStepperTouchBarFallbackView
- (void)drawRect:(NSRect)rect { (void)rect; }
@end

@implementation NSStepperTouchBarItem
+ (instancetype)stepperTouchBarItemWithIdentifier:(NSString *)identifier formatter:(NSFormatter *)formatter {
    NSStepperTouchBarItem *item = [[self alloc] initWithIdentifier:identifier];
    objc_setAssociatedObject(item, @selector(formatter), formatter, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return item;
}
+ (instancetype)stepperTouchBarItemWithIdentifier:(NSString *)identifier drawingHandler:(id)handler {
    NSStepperTouchBarItem *item = [[self alloc] initWithIdentifier:identifier];
    objc_setAssociatedObject(item, @selector(drawingHandler), handler, OBJC_ASSOCIATION_COPY_NONATOMIC);
    return item;
}
- (instancetype)initWithIdentifier:(NSString *)identifier {
    if ((self = [super initWithIdentifier:identifier])) {
        objc_setAssociatedObject(self, @selector(minValue), @0.0, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, @selector(maxValue), @100.0, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, @selector(increment), @1.0, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, @selector(value), @0.0, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}
- (id)view {
    if (!_stepperView) _stepperView = [[_NSStepperTouchBarFallbackView alloc] initWithFrame:(NSRect){ {0,0}, {120,30} }];
    return _stepperView;
}
- (double)minValue { return [objc_getAssociatedObject(self, _cmd) doubleValue]; }
- (double)maxValue { return [objc_getAssociatedObject(self, _cmd) doubleValue]; }
- (double)increment { return [objc_getAssociatedObject(self, _cmd) doubleValue]; }
- (double)value { return [objc_getAssociatedObject(self, _cmd) doubleValue]; }
- (void)setMinValue:(double)v { objc_setAssociatedObject(self, @selector(minValue), @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); if (self.value < v) self.value = v; }
- (void)setMaxValue:(double)v { objc_setAssociatedObject(self, @selector(maxValue), @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); if (self.value > v) self.value = v; }
- (void)setIncrement:(double)v { objc_setAssociatedObject(self, @selector(increment), @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (void)setValue:(double)v {
    if (isnan(v)) return;
    objc_setAssociatedObject(self, @selector(value), @(fmin(self.maxValue, fmax(self.minValue, v))), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (id)target { return target; }
- (void)setTarget:(id)v { target = v; }
- (SEL)action { return action; }
- (void)setAction:(SEL)v { action = v; }
- (NSString *)customizationLabel { return _customizationLabel ?: self.identifier; }
- (void)setCustomizationLabel:(NSString *)v { _customizationLabel = [v copy]; }
- (NSFormatter *)formatter { return objc_getAssociatedObject(self, @selector(formatter)); }
// TODO: Dispatch target/action from native Touch Bar input events; this
// fallback view intentionally exposes value and sizing without synthesizing UI.
@end
