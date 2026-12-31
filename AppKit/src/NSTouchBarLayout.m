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
+ (instancetype)toolbarLayoutWithVisualCenterX:(double)x { return [[self alloc] initWithVisualCenterX:x]; }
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
    NSArray *sideItems = items ?: @[], *middleItems = centerItems ?: @[];
    NSMutableArray *result = [NSMutableArray arrayWithCapacity:sideItems.count + middleItems.count];
    NSMutableArray *frames = [NSMutableArray arrayWithCapacity:sideItems.count + middleItems.count];
    double availableWidth = MAX(0.0, size.width);
    double availableHeight = MAX(0.0, size.height);
    double centerWidth = 0.0;
    for (id item in middleItems) {
        SEL selector = @selector(preferredSize);
        NSSize itemSize = [item respondsToSelector:selector] ? ((NSSize (*)(id, SEL))objc_msgSend)(item, selector) : NSZeroSize;
        centerWidth += MAX(0.0, itemSize.width);
    }
    if (middleItems.count > 1) centerWidth += self.defaultItemPadding * (middleItems.count - 1);
    if (self.standardCenterWidth > centerWidth) centerWidth = self.standardCenterWidth;
    double centerX = _centerX > 0.0 ? _centerX : availableWidth / 2.0;
    centerX = MAX(centerWidth / 2.0, MIN(availableWidth - centerWidth / 2.0, centerX));
    double sideLimit = MAX(0.0, availableWidth - centerWidth);
    NSMutableArray *sideWidths = [NSMutableArray arrayWithCapacity:sideItems.count];
    double sideWidth = 0.0;
    for (id item in sideItems) {
        SEL selector = @selector(preferredSize);
        NSSize itemSize = [item respondsToSelector:selector] ? ((NSSize (*)(id, SEL))objc_msgSend)(item, selector) : NSZeroSize;
        if (itemSize.width <= 0.0) itemSize.width = 32.0;
        [sideWidths addObject:@(itemSize.width)];
        sideWidth += itemSize.width;
    }
    if (sideItems.count > 1) sideWidth += self.defaultItemPadding * (sideItems.count - 1);
    if (!self.overflowPreventsReflow && sideWidth > sideLimit) {
        for (NSInteger index = (NSInteger)sideItems.count - 1; index >= 0 && sideWidth > sideLimit; index--) {
            id item = sideItems[(NSUInteger)index];
            SEL selector = @selector(participatesInOverflow);
            BOOL participates = [item respondsToSelector:selector] && ((signed char (*)(id, SEL))objc_msgSend)(item, selector);
            if (participates) {
                sideWidth -= [sideWidths[(NSUInteger)index] doubleValue];
                sideWidths[(NSUInteger)index] = @0.0;
            }
        }
    }
    double x = self.leadingWidgetWidth;
    for (NSUInteger index = 0; index < sideItems.count; index++) {
        double width = [sideWidths[index] doubleValue];
        id item = sideItems[index];
        if (width > 0.0 && sideWidth > sideLimit && sideLimit > 0.0) {
            SEL selector = @selector(compressedMinSize);
            NSSize compressed = [item respondsToSelector:selector] ? ((NSSize (*)(id, SEL))objc_msgSend)(item, selector) : NSZeroSize;
            width = MAX(compressed.width, width - (sideWidth - sideLimit) / MAX(1.0, (double)sideItems.count));
        }
        [frames addObject:[NSValue valueWithRect:NSMakeRect(x, 0.0, width, availableHeight)]];
        x += width + self.defaultItemPadding;
    }
    double middleX = centerX - centerWidth / 2.0;
    for (id item in middleItems) {
        SEL selector = @selector(preferredSize);
        NSSize itemSize = [item respondsToSelector:selector] ? ((NSSize (*)(id, SEL))objc_msgSend)(item, selector) : NSZeroSize;
        if (itemSize.width <= 0.0) itemSize.width = 32.0;
        double height = itemSize.height > 0.0 ? MIN(itemSize.height, availableHeight) : availableHeight;
        [frames addObject:[NSValue valueWithRect:NSMakeRect(middleX, (availableHeight - height) / 2.0, itemSize.width, height)]];
        middleX += itemSize.width + self.defaultItemPadding;
    }
    for (NSUInteger index = 0; index < frames.count; index++) {
        NSTouchBarItemAttributes *attributes = [[NSTouchBarItemAttributes alloc] init];
        attributes.frame = [frames[index] rectValue];
        [result addObject:attributes];
    }
    return result;
}
- (void)items:(NSArray *)items centerItems:(NSArray *)centerItems minSize:(NSSize *)minSize maxSize:(NSSize *)maxSize {
    double minimumWidth = 0.0, preferredWidth = 0.0, maximumWidth = 0.0;
    double minimumHeight = 0.0, maximumHeight = 0.0;
    BOOL unboundedWidth = NO, unboundedHeight = NO;
    NSArray *allItems = [(items ?: @[]) arrayByAddingObjectsFromArray:centerItems ?: @[]];
    for (id item in allItems) {
        SEL selector = @selector(minSize);
        NSSize s = [item respondsToSelector:selector]
            ? ((NSSize (*)(id, SEL))objc_msgSend)(item, selector) : NSZeroSize;
        minimumWidth += MAX(0.0, s.width);
        minimumHeight = MAX(minimumHeight, MAX(0.0, s.height));
        selector = @selector(preferredSize);
        NSSize preferred = [item respondsToSelector:selector]
            ? ((NSSize (*)(id, SEL))objc_msgSend)(item, selector) : s;
        preferredWidth += MAX(s.width, preferred.width);
        maximumWidth += MAX(s.width, preferred.width);
        maximumHeight = MAX(maximumHeight, MAX(s.height, preferred.height));
        selector = @selector(maxSize);
        if ([item respondsToSelector:selector]) {
            NSSize maximum = ((NSSize (*)(id, SEL))objc_msgSend)(item, selector);
            if (maximum.width >= CGFLOAT_MAX / 2.0) unboundedWidth = YES;
            else if (maximum.width > 0.0)
                maximumWidth += MAX(0.0, maximum.width - MAX(s.width, preferred.width));
            if (maximum.height >= CGFLOAT_MAX / 2.0) unboundedHeight = YES;
            else if (maximum.height > 0.0) maximumHeight = MAX(maximumHeight, maximum.height);
        }
    }
    NSUInteger count = allItems.count;
    double padding = count > 1 ? self.defaultItemPadding * (count - 1) : 0.0;
    minimumWidth += padding;
    preferredWidth += padding;
    maximumWidth += padding;
    if (self.centerIsPrincipal && centerItems.count > 0) {
        minimumWidth = MAX(minimumWidth, self.standardCenterWidth);
        preferredWidth = MAX(preferredWidth, self.standardCenterWidth);
        maximumWidth = MAX(maximumWidth, self.standardCenterWidth);
    }
    if (self.leadingWidgetWidth > 0.0) {
        minimumWidth += self.leadingWidgetWidth;
        preferredWidth += self.leadingWidgetWidth;
        maximumWidth += self.leadingWidgetWidth;
    }
    if (self.allowsSingleItemClipping && count == 1) minimumWidth = 0.0;
    if (minSize) *minSize = NSMakeSize(minimumWidth, minimumHeight);
    if (maxSize) *maxSize = NSMakeSize(unboundedWidth ? CGFLOAT_MAX : MAX(preferredWidth, maximumWidth),
                                       unboundedHeight ? CGFLOAT_MAX : maximumHeight);
}
- (double)layout:(id)layout visualCenterXForCenterItems:(NSArray *)items { (void)layout; (void)items; return _centerX; }
@end
