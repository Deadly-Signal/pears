// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBar.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
@implementation NSGroupTouchBarItem
+ (instancetype)groupItemWithIdentifier:(NSString *)identifier items:(NSArray *)items {
    NSGroupTouchBarItem *group = [[self alloc] initWithIdentifier:identifier];
    NSTouchBar *bar = [[NSTouchBar alloc] init]; [bar setDefaultItemIdentifiers:[items valueForKey:@"identifier"]];
    for (id item in items) [bar addItem:item];
    group.groupTouchBar = bar; return group;
}
- (NSTouchBar *)groupTouchBar { return _groupTouchBar; }
- (void)setGroupTouchBar:(NSTouchBar *)v { _groupTouchBar = v; }
- (NSString *)customizationLabel { return _customizationLabel ?: self.identifier; }
- (void)setCustomizationLabel:(NSString *)v { _customizationLabel = [v copy]; }
- (long long)groupUserInterfaceLayoutDirection { return _groupUserInterfaceLayoutDirection; }
- (void)setGroupUserInterfaceLayoutDirection:(long long)v { _groupUserInterfaceLayoutDirection = v; }
- (BOOL)prefersEqualWidths { return [objc_getAssociatedObject(self, @selector(prefersEqualWidths)) boolValue]; }
- (void)setPrefersEqualWidths:(BOOL)v { objc_setAssociatedObject(self, @selector(prefersEqualWidths), @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (double)preferredItemWidth { return [objc_getAssociatedObject(self, @selector(preferredItemWidth)) doubleValue]; }
- (void)setPreferredItemWidth:(double)v { objc_setAssociatedObject(self, @selector(preferredItemWidth), @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
@end
