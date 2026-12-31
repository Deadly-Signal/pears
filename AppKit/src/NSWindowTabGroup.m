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
static char NSWindowTabGroupSelectedWindowKey;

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
    NSArray *items = objc_getAssociatedObject(self, &NSWindowTabGroupWindowsKey);
    return items ? [items copy] : @[];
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
    if (![items containsObject:self.selectedWindow])
        self.selectedWindow = window;
}

- (void)removeWindow:(NSWindow *)window
{
    NSMutableArray *items = objc_getAssociatedObject(self, &NSWindowTabGroupWindowsKey);
    if (window == nil)
        return;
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
    // No tab-bar item class is part of this implementation; nil is the safe
    // result until a caller supplies an actual plus-tab integration object.
    return nil;
}

- (NSWindow *)selectedWindow
{
    NSWindow *selected = objc_getAssociatedObject(self, &NSWindowTabGroupSelectedWindowKey);
    NSArray *items = objc_getAssociatedObject(self, &NSWindowTabGroupWindowsKey);
    return [items indexOfObjectIdenticalTo:selected] == NSNotFound ? nil : selected;
}

- (void)setSelectedWindow:(NSWindow *)window
{
    NSArray *items = objc_getAssociatedObject(self, &NSWindowTabGroupWindowsKey);
    objc_setAssociatedObject(self, &NSWindowTabGroupSelectedWindowKey,
                             [items indexOfObjectIdenticalTo:window] == NSNotFound ? nil : window,
                             OBJC_ASSOCIATION_ASSIGN);
}

@synthesize identifier = _identifier;

@end
