// SPDX-License-Identifier: MIT
#import <AppKit/NSWindowTab.h>
#import <Foundation/NSValue.h>
#import <objc/runtime.h>

static char NSWindowTabMinimumSizeKey;
static char NSWindowTabIdentifierKey;
static char NSWindowTabSelectedKey;
static char NSWindowTabCloseButtonVisibleKey;

@implementation NSWindowTab

- (NSSize)minimumSize
{
    NSValue *value = objc_getAssociatedObject(self, &NSWindowTabMinimumSizeKey);
    return value ? [value sizeValue] : NSZeroSize;
}

- (void)setMinimumSize:(NSSize)size
{
    objc_setAssociatedObject(self, &NSWindowTabMinimumSizeKey,
                             [NSValue valueWithSize:size], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (NSString *)identifier
{
    return objc_getAssociatedObject(self, &NSWindowTabIdentifierKey);
}

- (void)setIdentifier:(NSString *)identifier
{
    objc_setAssociatedObject(self, &NSWindowTabIdentifierKey, identifier,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
}

- (BOOL)isSelected
{
    return [objc_getAssociatedObject(self, &NSWindowTabSelectedKey) boolValue];
}

- (void)setSelected:(BOOL)selected
{
    objc_setAssociatedObject(self, &NSWindowTabSelectedKey, @(selected),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (BOOL)closeButtonVisible
{
    NSNumber *value = objc_getAssociatedObject(self, &NSWindowTabCloseButtonVisibleKey);
    return value ? value.boolValue : YES;
}

- (void)setCloseButtonVisible:(BOOL)visible
{
    objc_setAssociatedObject(self, &NSWindowTabCloseButtonVisibleKey, @(visible),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

@synthesize title = _title;
@synthesize attributedTitle = _attributedTitle;
@synthesize toolTip = _toolTip;
@synthesize image = _image;
@synthesize accessoryView = _accessoryView;
@synthesize window = _window;
@synthesize showIcon = _showIcon;

- (NSTabBarItem *)tabBarItem
{
    return _tabBarItem;
}

- (void)dealloc
{
    // TODO: Detach and release the native tab-bar item when tab UI integration exists.
}

@end
