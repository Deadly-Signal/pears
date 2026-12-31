// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarLayout.h>
#import <AppKit/NSTouchBarItemAttributes.h>
#import <Foundation/NSNumber.h>
#import <objc/message.h>
#import <objc/runtime.h>
static char PBLayoutValues[12];
static double PBGetNumber(id object, NSUInteger index, double fallback) { NSNumber *number = objc_getAssociatedObject(object, &PBLayoutValues[index]); return number ? number.doubleValue : fallback; }
static void PBSetNumber(id object, NSUInteger index, double value) { objc_setAssociatedObject(object, &PBLayoutValues[index], @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
@implementation NSTouchBarLayout
+ (instancetype)touchBarLayoutWithVisualCenterX:(double)x { return [[self alloc] initWithVisualCenterX:x]; }
- (instancetype)init { return [self initWithVisualCenterX:0.0]; }
- (instancetype)initWithVisualCenterX:(double)x { if ((self = [super init])) _centerX = x; return self; }
- (double)visualCenterX { return _centerX; }
- (void)setVisualCenterX:(double)value { _centerX = value; }
- (double)defaultItemPadding { return PBGetNumber(self, 0, 8.0); }
- (void)setDefaultItemPadding:(double)value { PBSetNumber(self, 0, value); }
- (signed char)enforcesUniformHeight { return (signed char)PBGetNumber(self, 1, 0); }
- (void)setEnforcesUniformHeight:(signed char)value { PBSetNumber(self, 1, value); }
- (signed char)isCenterPrincipal { return (signed char)PBGetNumber(self, 2, 0); }
- (void)setCenterIsPrincipal:(signed char)value { PBSetNumber(self, 2, value); }
- (long long)accessoryUserInterfaceLayoutDirection { return (long long)PBGetNumber(self, 3, 0); }
- (void)setAccessoryUserInterfaceLayoutDirection:(long long)value { PBSetNumber(self, 3, (double)value); }
- (long long)itemUserInterfaceLayoutDirection { return (long long)PBGetNumber(self, 4, 0); }
- (void)setItemUserInterfaceLayoutDirection:(long long)value { PBSetNumber(self, 4, (double)value); }
- (double)standardCenterWidth { return PBGetNumber(self, 5, 0); }
- (void)setStandardCenterWidth:(double)value { PBSetNumber(self, 5, value); }
- (double)leadingWidgetWidth { return PBGetNumber(self, 6, 0); }
- (void)setLeadingWidgetWidth:(double)value { PBSetNumber(self, 6, value); }
- (signed char)allowsSingleItemClipping { return (signed char)PBGetNumber(self, 7, 0); }
- (void)setAllowsSingleItemClipping:(signed char)value { PBSetNumber(self, 7, value); }
- (signed char)centerRequiresTrueCenterLayout { return (signed char)PBGetNumber(self, 8, 0); }
- (void)setCenterRequiresTrueCenterLayout:(signed char)value { PBSetNumber(self, 8, value); }
- (signed char)overlayRequiresTrueCenterLayout { return (signed char)PBGetNumber(self, 9, 0); }
- (void)setOverlayRequiresTrueCenterLayout:(signed char)value { PBSetNumber(self, 9, value); }
- (signed char)overflowPreventsReflow { return (signed char)PBGetNumber(self, 10, 0); }
- (void)setOverflowPreventsReflow:(signed char)value { PBSetNumber(self, 10, value); }
- (signed char)overflowRequired { return (signed char)PBGetNumber(self, 11, 0); }
- (void)setOverflowRequired:(signed char)value { PBSetNumber(self, 11, value); }
- (NSArray *)attributesOfItems:(NSArray *)items centerItems:(NSArray *)centerItems givenSize:(NSSize)size {
    // TODO: Replace the linear fallback with NSBarLayout's measured overflow and center constraints.
    NSMutableArray *result = [NSMutableArray array]; NSArray *all = [items arrayByAddingObjectsFromArray:centerItems ?: @[]]; double x = 0.0;
    for (id item in all) {
        SEL sizeSelector = @selector(preferredSize);
        NSSize itemSize = [item respondsToSelector:sizeSelector]
            ? ((NSSize (*)(id, SEL))objc_msgSend)(item, sizeSelector) : NSZeroSize;
        if (itemSize.width <= 0.0) itemSize.width = 32.0;
        if (itemSize.height <= 0.0) itemSize.height = size.height;
        NSTouchBarItemAttributes *attributes = [[NSTouchBarItemAttributes alloc] init];
        attributes.frame = NSMakeRect(x, 0.0, itemSize.width, MIN(itemSize.height, size.height));
        [result addObject:attributes]; x += itemSize.width + self.defaultItemPadding;
    }
    return result;
}
- (void)items:(NSArray *)items centerItems:(NSArray *)centerItems minSize:(NSSize *)minSize maxSize:(NSSize *)maxSize {
    // TODO: Include compression, clipping, and principal-item constraints in the returned bounds.
    double width = 0.0, height = 0.0;
    for (id item in [items arrayByAddingObjectsFromArray:centerItems ?: @[]]) {
        SEL selector = @selector(minSize);
        NSSize s = [item respondsToSelector:selector]
            ? ((NSSize (*)(id, SEL))objc_msgSend)(item, selector) : NSZeroSize;
        width += s.width; height = MAX(height, s.height);
    }
    if (minSize) *minSize = NSMakeSize(width, height);
    if (maxSize) *maxSize = NSMakeSize(CGFLOAT_MAX, CGFLOAT_MAX);
}
- (double)layout:(id)layout visualCenterXForCenterItems:(NSArray *)items { (void)layout; (void)items; return _centerX; }
@end
