// SPDX-License-Identifier: MIT
#import <AppKit/NSScrollAnimationHelper.h>
#import <Foundation/NSValue.h>
#import <objc/runtime.h>
#import <math.h>

static char PearsScrollHelperDelegateKey, PearsScrollHelperCompletionKey;
static char PearsScrollHelperRetryKey, PearsScrollHelperStartKey, PearsScrollHelperTargetKey;
static char PearsScrollHelperCurrentKey;

@implementation NSScrollAnimationHelper
- (instancetype)initWithDelegate:(id<NSScrollAnimationHelperDelegate>)delegate
{
    self = [super init];
    if (self != nil)
        objc_setAssociatedObject(self, &PearsScrollHelperDelegateKey, delegate,
                                 OBJC_ASSOCIATION_ASSIGN);
    return self;
}
- (void)setCompletionHandler:(void (^)(void))handler
{ objc_setAssociatedObject(self, &PearsScrollHelperCompletionKey, handler, OBJC_ASSOCIATION_COPY_NONATOMIC); }
- (void (^)(void))completionHandler
{ return objc_getAssociatedObject(self, &PearsScrollHelperCompletionKey); }
- (void)setFocusNavigationRetryHandler:(void (^)(void))handler
{ objc_setAssociatedObject(self, &PearsScrollHelperRetryKey, handler, OBJC_ASSOCIATION_COPY_NONATOMIC); }
- (void (^)(void))focusNavigationRetryHandler
{ return objc_getAssociatedObject(self, &PearsScrollHelperRetryKey); }
- (NSPoint)targetOrigin
{
    NSValue *value = objc_getAssociatedObject(self, &PearsScrollHelperTargetKey);
    return value != nil ? value.pointValue : NSZeroPoint;
}
- (signed char)_isAnimating
{
    return self.isAnimating;
}

- (void)setIsScrollDueToUserAction:(signed char)action
{
    _flags.isScrollDueToUserAction = action != 0;
}

- (void)setLogPerformanceAnalysis:(signed char)enabled
{
    _flags.logPerformanceAnalysis = enabled != 0;
}

- (void)scrollToPoint:(NSPoint)point
{
    if (!isfinite(point.x) || !isfinite(point.y))
        return;
    NSPoint current = [objc_getAssociatedObject(self, &PearsScrollHelperCurrentKey) pointValue];
    objc_setAssociatedObject(self, &PearsScrollHelperStartKey,
        [NSValue valueWithPoint:current], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self changeDestinationToPoint:point];
    self.currentProgress = 0.0f;
    [self startAnimation];
}
- (void)changeDestinationToPoint:(NSPoint)point
{
    if (isfinite(point.x) && isfinite(point.y))
        objc_setAssociatedObject(self, &PearsScrollHelperTargetKey,
            [NSValue valueWithPoint:point], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)setCurrentProgress:(float)progress
{
    [super setCurrentProgress:progress];
    NSValue *startValue = objc_getAssociatedObject(self, &PearsScrollHelperStartKey);
    NSPoint start = startValue != nil ? startValue.pointValue : NSZeroPoint;
    NSPoint target = self.targetOrigin;
    double fraction = fmin(1.0, fmax(0.0, (double)progress));
    id delegate = objc_getAssociatedObject(self, &PearsScrollHelperDelegateKey);
    NSPoint current = NSMakePoint(start.x + (target.x - start.x) * fraction,
                                  start.y + (target.y - start.y) * fraction);
    objc_setAssociatedObject(self, &PearsScrollHelperCurrentKey,
        [NSValue valueWithPoint:current], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if ([delegate respondsToSelector:@selector(scrollAnimationHelper:scrollToPoint:)])
        [delegate scrollAnimationHelper:self scrollToPoint:current];
    if (progress >= 1.0f) {
        [self stopAnimation];
        if (self.completionHandler != nil)
            self.completionHandler();
    }
}
@end
