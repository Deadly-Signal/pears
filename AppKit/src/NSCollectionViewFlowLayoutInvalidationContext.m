// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionViewFlowLayout.h>
#import <Foundation/NSValue.h>
#import <objc/runtime.h>

static char PearsContentSizeAdjustmentKey;
static char PearsScrollOriginAdjustmentKey;

@implementation NSCollectionViewFlowLayoutInvalidationContext

- (BOOL)invalidateFlowLayoutDelegateMetrics
{
    return _flowLayoutInvalidationFlags.invalidateDelegateMetrics != 0;
}

- (void)setInvalidateFlowLayoutDelegateMetrics:(BOOL)value
{
    _flowLayoutInvalidationFlags.invalidateDelegateMetrics = value ? 1U : 0U;
}

- (BOOL)invalidateFlowLayoutAttributes
{
    return _flowLayoutInvalidationFlags.invalidateAttributes != 0;
}

- (void)setInvalidateFlowLayoutAttributes:(BOOL)value
{
    _flowLayoutInvalidationFlags.invalidateAttributes = value ? 1U : 0U;
}

- (NSSize)contentSizeAdjustment
{
    NSValue *value = objc_getAssociatedObject(self, &PearsContentSizeAdjustmentKey);
    return value != nil ? [value sizeValue] : NSZeroSize;
}

- (void)setContentSizeAdjustment:(NSSize)value
{
    objc_setAssociatedObject(self, &PearsContentSizeAdjustmentKey,
        [NSValue valueWithSize:value], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (NSPoint)scrollOriginAdjustment
{
    NSValue *value = objc_getAssociatedObject(self, &PearsScrollOriginAdjustmentKey);
    return value != nil ? [value pointValue] : NSZeroPoint;
}

- (void)setScrollOriginAdjustment:(NSPoint)value
{
    objc_setAssociatedObject(self, &PearsScrollOriginAdjustmentKey,
        [NSValue valueWithPoint:value], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
@end
