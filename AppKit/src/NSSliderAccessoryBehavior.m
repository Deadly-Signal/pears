// SPDX-License-Identifier: MIT
#import <AppKit/NSSliderAccessoryBehavior.h>
#import <AppKit/NSSliderAccessory.h>
#import <AppKit/NSSlider.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSNumber.h>
#import <objc/message.h>
#import <objc/runtime.h>
#include <math.h>

enum {
    PearsAccessoryAutomatic = 0,
    PearsAccessoryStep = 1,
    PearsAccessoryReset = 2,
    PearsAccessoryHandler = 3,
    PearsAccessoryTarget = 4,
    PearsAccessoryRange = 5,
    PearsAccessoryBreakpoint = 6,
    PearsAccessoryDelta = 7
};

static char PearsAccessoryBehaviorDataKey;
static char PearsAccessoryBehaviorKindKey;

static unsigned char PearsAccessoryKind(id behavior)
{
    return (unsigned char)[objc_getAssociatedObject(behavior,
        &PearsAccessoryBehaviorKindKey) unsignedCharValue];
}

static void PearsSetAccessoryKind(id behavior, unsigned char kind)
{
    objc_setAssociatedObject(behavior, &PearsAccessoryBehaviorKindKey, @(kind),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

@implementation NSSliderAccessoryBehavior

+ (instancetype)automaticBehavior { return [[self alloc] init]; }
+ (instancetype)continuousBehavior { return [self automaticBehavior]; }
+ (instancetype)valueStepBehavior
{
    NSSliderAccessoryBehavior *result = [[self alloc] init];
    PearsSetAccessoryKind(result, PearsAccessoryStep);
    return result;
}
+ (instancetype)valueResetBehavior
{
    NSSliderAccessoryBehavior *result = [[self alloc] init];
    PearsSetAccessoryKind(result, PearsAccessoryReset);
    return result;
}
+ (instancetype)behaviorWithHandler:(NSSliderAccessoryActionHandler)handler
{
    NSSliderAccessoryBehavior *result = [[self alloc] init];
    PearsSetAccessoryKind(result, PearsAccessoryHandler);
    objc_setAssociatedObject(result, &PearsAccessoryBehaviorDataKey, handler,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    return result;
}
+ (instancetype)behaviorWithTarget:(id)target action:(SEL)action
{
    NSSliderAccessoryBehavior *result = [[self alloc] init];
    PearsSetAccessoryKind(result, PearsAccessoryTarget);
    objc_setAssociatedObject(result, &PearsAccessoryBehaviorDataKey,
        @[target ?: [NSNull null], NSStringFromSelector(action ?: sel_registerName(""))],
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return result;
}
+ (instancetype)actionBehaviorWithTarget:(id)target action:(SEL)action
{
    return [self behaviorWithTarget:target action:action];
}
+ (instancetype)rangedBehavior
{
    NSSliderAccessoryBehavior *result = [[self alloc] init];
    PearsSetAccessoryKind(result, PearsAccessoryRange);
    return result;
}
+ (instancetype)breakpointBehavior
{
    NSSliderAccessoryBehavior *result = [[self alloc] init];
    PearsSetAccessoryKind(result, PearsAccessoryBreakpoint);
    return result;
}
+ (instancetype)valueDeltaBehavior:(double)delta
{
    NSSliderAccessoryBehavior *result = [[self alloc] init];
    PearsSetAccessoryKind(result, PearsAccessoryDelta);
    objc_setAssociatedObject(result, &PearsAccessoryBehaviorDataKey, @(delta),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return result;
}
- (BOOL)repeatsOnLongPressForAccessory:(NSSliderAccessory *)accessory
{
    (void)accessory;
    unsigned char kind = PearsAccessoryKind(self);
    return kind == PearsAccessoryStep || kind == PearsAccessoryDelta;
}
- (void)handleAction:(id)action
{
    [self performAction:action];
}
- (void)performAction:(id)action
{
    if ([action isKindOfClass:[NSSliderAccessory class]])
        [self performActionForAccessory:action];
}
- (void)performActionForAccessory:(NSSliderAccessory *)accessory
{
    if (accessory == nil || !accessory.isEnabled)
        return;
    NSSlider *slider = accessory.enclosingSlider;
    unsigned char kind = PearsAccessoryKind(self);
    if (kind == PearsAccessoryHandler) {
        NSSliderAccessoryActionHandler handler =
            objc_getAssociatedObject(self, &PearsAccessoryBehaviorDataKey);
        if (handler != nil)
            handler(accessory);
        return;
    }
    if (kind == PearsAccessoryTarget) {
        NSArray *pair = objc_getAssociatedObject(self, &PearsAccessoryBehaviorDataKey);
        id target = pair.count > 0 ? pair[0] : nil;
        SEL action = pair.count > 1 ? NSSelectorFromString(pair[1]) : NULL;
        if (target != nil && target != [NSNull null] && action != NULL &&
            [target respondsToSelector:action])
            ((void (*)(id, SEL, id))objc_msgSend)(target, action, accessory);
        return;
    }
    if (slider == nil)
        return;
    double minimum = slider.minimumValue;
    double maximum = slider.maximumValue;
    double step = slider.incrementValue;
    if (!(step > 0.0) || !isfinite(step))
        step = (maximum > minimum && isfinite(maximum - minimum)) ?
            (maximum - minimum) / 10.0 : 1.0;
    if (kind == PearsAccessoryReset) {
        slider.doubleValue = minimum;
    } else if (kind == PearsAccessoryStep ||
               kind == PearsAccessoryDelta ||
               kind == PearsAccessoryAutomatic) {
        id data = objc_getAssociatedObject(self, &PearsAccessoryBehaviorDataKey);
        double delta = kind == PearsAccessoryDelta ?
            [data doubleValue] : step;
        if (!isfinite(delta) || delta == 0.0)
            delta = step;
        slider.doubleValue += delta;
    } else if (kind == PearsAccessoryRange ||
               kind == PearsAccessoryBreakpoint) {
        // TODO: Match range and breakpoint accessory semantics when their
        // private container protocol is reimplemented; this is a safe endpoint.
        slider.doubleValue = maximum;
    }
    if (slider.action != NULL)
        [slider sendAction:slider.action to:slider.target];
}
- (id)copyWithZone:(NSZone *)zone
{
    NSSliderAccessoryBehavior *copy = [[[self class] allocWithZone:zone] init];
    unsigned char kind = PearsAccessoryKind(self);
    PearsSetAccessoryKind(copy, kind);
    id data = objc_getAssociatedObject(self, &PearsAccessoryBehaviorDataKey);
    if (data != nil)
        objc_setAssociatedObject(copy, &PearsAccessoryBehaviorDataKey, data,
            kind == PearsAccessoryHandler ?
                OBJC_ASSOCIATION_COPY_NONATOMIC : OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return copy;
}
- (void)encodeWithCoder:(id)coder
{
    unsigned char kind = PearsAccessoryKind(self);
    [coder encodeInteger:kind forKey:@"kind"];
    if (kind == PearsAccessoryDelta)
        [coder encodeObject:objc_getAssociatedObject(self, &PearsAccessoryBehaviorDataKey)
                     forKey:@"data"];
}
- (instancetype)initWithCoder:(id)coder
{
    self = [self init];
    if (self != nil) {
        unsigned char kind = (unsigned char)[coder decodeIntegerForKey:@"kind"];
        if (kind > PearsAccessoryDelta)
            kind = PearsAccessoryAutomatic;
        PearsSetAccessoryKind(self, kind);
        if (kind == PearsAccessoryDelta)
            objc_setAssociatedObject(self, &PearsAccessoryBehaviorDataKey,
                [coder decodeObjectForKey:@"data"], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}
@end
