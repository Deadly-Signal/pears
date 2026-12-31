// SPDX-License-Identifier: MIT
#import <AppKit/NSWindowTabGroup.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char NSWindowTabGroupWindowsKey;
static char NSWindowTabGroupTabBarEnabledKey;
static char NSWindowTabGroupShowOneKey;
static char NSWindowTabGroupOverviewKey;

@implementation NSWindowTabGroup

- (instancetype)init
{
    return [self initWithTabbingIdentifier:nil];
}

- (instancetype)initWithTabbingIdentifier:(NSString *)identifier
{
    self = [super init];
    if (self) {
        _identifier = [identifier copy];
        objc_setAssociatedObject(self, &NSWindowTabGroupWindowsKey,
                                 [NSMutableArray array], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}

- (NSArray *)windows
{
    return [objc_getAssociatedObject(self, &NSWindowTabGroupWindowsKey) copy];
}

- (void)addWindow:(NSWindow *)window
{
    [self insertWindow:window atIndex:[self windows].count];
}

- (void)insertWindow:(NSWindow *)window atIndex:(NSInteger)index
{
    if (!window)
        return;
    NSMutableArray *items = objc_getAssociatedObject(self, &NSWindowTabGroupWindowsKey);
    if ([items containsObject:window])
        [items removeObject:window];
    NSUInteger position = index < 0 ? 0 : (NSUInteger)index;
    if (position > items.count)
        position = items.count;
    [items insertObject:window atIndex:position];
    if (!self.selectedWindow)
        self.selectedWindow = window;
}

- (void)removeWindow:(NSWindow *)window
{
    NSMutableArray *items = objc_getAssociatedObject(self, &NSWindowTabGroupWindowsKey);
    NSUInteger index = [items indexOfObjectIdenticalTo:window];
    if (index == NSNotFound)
        return;
    [items removeObjectAtIndex:index];
    if (self.selectedWindow == window)
        self.selectedWindow = items.count ? items[MIN(index, items.count - 1)] : nil;
}

- (BOOL)isTabBarEnabled
{
    return [objc_getAssociatedObject(self, &NSWindowTabGroupTabBarEnabledKey) boolValue];
}

- (void)setTabBarEnabled:(BOOL)enabled
{
    objc_setAssociatedObject(self, &NSWindowTabGroupTabBarEnabledKey, @(enabled),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (BOOL)shouldShowTabBarWithOneItem
{
    return [objc_getAssociatedObject(self, &NSWindowTabGroupShowOneKey) boolValue];
}

- (void)setShouldShowTabBarWithOneItem:(BOOL)value
{
    objc_setAssociatedObject(self, &NSWindowTabGroupShowOneKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (BOOL)isOverviewVisible
{
    return [objc_getAssociatedObject(self, &NSWindowTabGroupOverviewKey) boolValue];
}

- (void)setOverviewVisible:(BOOL)value
{
    objc_setAssociatedObject(self, &NSWindowTabGroupOverviewKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (BOOL)isTabBarVisible
{
    return self.isTabBarEnabled && (self.shouldShowTabBarWithOneItem || self.windows.count > 1);
}

- (id)plusTab
{
    return nil; // TODO: Create a plus-tab model once the tab-bar UI is integrated.
}

@synthesize identifier = _identifier;

@end
