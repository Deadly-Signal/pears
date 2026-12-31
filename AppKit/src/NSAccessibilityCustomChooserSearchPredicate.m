// SPDX-License-Identifier: MIT
#import <AppKit/NSAccessibilityCustom.h>
@implementation NSAccessibilityCustomChooserSearchPredicate
@synthesize currentItem = _currentItem, searchDirection = _searchDirection, filterText = _filterText;
- (signed char)selectCurrentItem
{
    id element = self.currentItem.targetElement;
    if (element == nil) return 0;
    SEL selector = NSSelectorFromString(@"accessibilityPerformPress");
    if (![element respondsToSelector:selector]) return 0;
    signed char (*perform)(id, SEL) = (signed char (*)(id, SEL))[element methodForSelector:selector];
    return perform(element, selector) != 0;
}
@end
