// SPDX-License-Identifier: MIT
#import <AppKit/NSToolbar.h>
#import <AppKit/NSDesktopConstants.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSView.h>
#import <AppKit/NSButton.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSAccessibility.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSPanel.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSUserDefaults.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSValue.h>
#import <limits.h>
#import <math.h>
#import <objc/message.h>
#import <objc/runtime.h>

NSString * const NSToolbarWillAddItemNotification =
    @"NSToolbarWillAddItemNotification";
NSString * const NSToolbarDidRemoveItemNotification =
    @"NSToolbarDidRemoveItemNotification";

static NSMapTable *PearsToolbarItemTargets;
static char PearsToolbarItemActionKey;
static char PearsToolbarGroupSelectedIndexKey;
static char PearsToolbarApplyingConfigurationKey;
static char PearsToolbarAvailableWidthKey;
static char PearsToolbarClippedItemsKey;
static char PearsToolbarItemVisibilityPriorityKey;
static char PearsToolbarItemAutovalidatesKey;
static char PearsToolbarItemGeneratedViewKey;
static char PearsToolbarItemGeneratedMenuRepresentationKey;
static char PearsToolbarLogicalWindowKey;
static char PearsToolbarCustomizationIdentifierKey;
static char PearsToolbarCustomizationOwnerKey;
static char PearsToolbarDefaultsObserverKey;

@interface PearsToolbarLogicalWindow : NSObject
@property (nonatomic, weak) NSWindow *window;
@end
@implementation PearsToolbarLogicalWindow
@end

@interface PearsToolbarView : NSView {
    __weak NSToolbar *_toolbar;
    NSButton *_overflowButton;
}
- (void)setToolbar:(NSToolbar *)toolbar;
- (void)layoutToolbar;
- (void)showOverflowMenu:(id)sender;
- (id)accessibilityRoleAttribute;
- (id)accessibilityOverflowButtonAttribute;
- (signed char)accessibilityIsOverflowButtonAttributeSettable;
@end

@interface PearsToolbarOverflowButton : NSButton
- (id)accessibilityRoleAttribute;
- (id)accessibilityLabelAttribute;
@end

@interface PearsToolbarGroupView : NSView
- (void)setGroup:(NSToolbarItemGroup *)group;
- (void)configureForDisplayMode:(NSUInteger)displayMode;
@end

@implementation PearsToolbarOverflowButton
- (id)accessibilityRoleAttribute { return NSAccessibilityButtonRole; }
- (id)accessibilityLabelAttribute { return @"More toolbar items"; }
@end

@implementation PearsToolbarGroupView {
    __weak NSToolbarItemGroup *_group;
}
- (void)setGroup:(NSToolbarItemGroup *)group
{
    if (_group == group && self.subviews.count == group.subitems.count)
        return;
    _group = group;
    for (NSView *view in [self.subviews copy])
        [view removeFromSuperview];
    NSUInteger index = 0;
    for (NSToolbarItem *item in group.subitems) {
        NSButton *button = [[NSButton alloc] initWithFrame:NSZeroRect];
        button.bezelStyle = NSBezelStyleToolbar;
        button.target = group;
        button.action = @selector(_performToolbarGroupAction:);
        button.tag = (long long)index++;
        button.enabled = item.isEnabled;
        button.title = item.label.length > 0 ? item.label : (item.title ?: @"");
        button.image = item.image;
        button.toolTip = item.toolTip;
        [self addSubview:button];
    }
}
- (void)configureForDisplayMode:(NSUInteger)displayMode
{
    NSToolbarItemGroup *group = _group;
    NSUInteger count = self.subviews.count;
    if (group == nil || count == 0)
        return;
    double width = NSWidth(self.bounds) / (double)count;
    for (NSUInteger index = 0; index < count; index++) {
        NSButton *button = (NSButton *)self.subviews[index];
        NSToolbarItem *item = group.subitems[index];
        button.frame = NSMakeRect((double)index * width, 0.0, width,
                                  NSHeight(self.bounds));
        button.title = displayMode == 1 ? @"" :
            (item.label.length > 0 ? item.label : (item.title ?: @""));
        button.image = displayMode == 3 ? nil : item.image;
        button.enabled = item.isEnabled && group.isEnabled;
        button.state = group.selectedIndex == (long long)index ? 1 : 0;
        NSView *next = index + 1 < count ? self.subviews[index + 1] : nil;
        [button setNextKeyView:next];
    }
}
@end

@interface NSToolbarItem (PearsToolbarItemLayout)
- (void)pearsToolbarItemDidChange;
- (NSMenuItem *)_menuFormRepresentationForOverflowMenu;
@end

@interface NSToolbarItemGroup (PearsToolbarGroupAction)
- (void)_performToolbarGroupAction:(id)sender;
@end

@interface NSToolbar (PearsToolbarLayout)
- (void)pearsSetAvailableWidth:(double)width;
- (NSArray *)pearsClippedItems;
- (BOOL)pearsHasOverflowItems;
- (NSView *)pearsToolbarView;
- (double)pearsToolbarHeight;
- (void)pearsToolbarItemsDidChange;
- (NSMenu *)pearsOverflowMenu;
@end

@interface NSWindow (PearsToolbarLayoutNotification)
- (NSToolbar *)toolbar;
- (void)setToolbar:(NSToolbar *)toolbar;
- (void)pearsToolbarDidChange;
@end

@class PearsToolbarCustomizationPanel;
@interface NSToolbar (PearsCustomizationLifecycle)
- (NSArray *)_allowedItemIdentifiers;
- (NSArray *)items;
- (void)insertItemWithItemIdentifier:(NSString *)identifier atIndex:(long long)index;
- (void)removeItemWithItemIdentifier:(NSString *)identifier;
- (void)pearsCustomizationPanelDidClose:(id)panel;
@end

static NSString *PearsToolbarConfigurationDefaultsKey(NSString *name)
{
    if (name.length == 0)
        return nil;
    return [@"NSToolbar.Configuration." stringByAppendingString:name];
}

@interface PearsToolbarDefaultsObserver : NSObject
@property (nonatomic, weak) NSToolbar *toolbar;
- (void)defaultsDidChange:(NSNotification *)notification;
@end

@implementation PearsToolbarDefaultsObserver
- (void)defaultsDidChange:(NSNotification *)notification
{
    (void)notification;
    NSToolbar *toolbar = self.toolbar;
    if (toolbar.autosavesConfiguration && toolbar.identifier.length > 0)
        (void)[toolbar setConfigurationUsingName:toolbar.identifier];
}
@end

static void PearsToolbarObserveDefaults(NSToolbar *toolbar, BOOL observe)
{
    PearsToolbarDefaultsObserver *observer = objc_getAssociatedObject(
        toolbar, &PearsToolbarDefaultsObserverKey);
    if (!observe) {
        if (observer != nil)
            [[NSNotificationCenter defaultCenter] removeObserver:observer];
        objc_setAssociatedObject(toolbar, &PearsToolbarDefaultsObserverKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }
    if (observer == nil) {
        observer = [[PearsToolbarDefaultsObserver alloc] init];
        observer.toolbar = toolbar;
        objc_setAssociatedObject(toolbar, &PearsToolbarDefaultsObserverKey,
                                 observer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [[NSNotificationCenter defaultCenter]
            addObserver:observer selector:@selector(defaultsDidChange:)
            name:NSUserDefaultsDidChangeNotification object:nil];
    }
}

static BOOL PearsToolbarIsApplyingConfiguration(NSToolbar *toolbar)
{
    return [objc_getAssociatedObject(toolbar,
                                     &PearsToolbarApplyingConfigurationKey)
                boolValue];
}

static void PearsToolbarSaveIfNeeded(NSToolbar *toolbar)
{
    if (toolbar.autosavesConfiguration &&
        !PearsToolbarIsApplyingConfiguration(toolbar))
        [toolbar saveConfigurationUsingName:toolbar.identifier];
}

static BOOL PearsToolbarCanSelectIdentifier(NSToolbar *toolbar,
                                             NSString *identifier)
{
    if (identifier == nil)
        return YES;
    NSArray *selectableItems = toolbar._selectableItems;
    for (NSToolbarItem *item in selectableItems)
        if ([item.itemIdentifier isEqualToString:identifier])
            return YES;
    return NO;
}

static BOOL PearsToolbarContainsVisibleSelectableIdentifier(
    NSToolbar *toolbar, NSString *identifier)
{
    if (identifier == nil)
        return YES;
    for (NSToolbarItem *item in toolbar._selectableItems)
        if ([item.itemIdentifier isEqualToString:identifier] &&
            item.isVisible && !item.isHidden)
            return YES;
    return NO;
}

static BOOL PearsToolbarIdentifierIsFlexibleSpace(NSString *identifier)
{
    return [identifier isEqualToString:NSToolbarFlexibleSpaceItemIdentifier];
}

static BOOL PearsToolbarIdentifierIsFixedSpace(NSString *identifier)
{
    return [identifier isEqualToString:NSToolbarSpaceItemIdentifier];
}

static BOOL PearsToolbarIdentifierIsSeparator(NSString *identifier)
{
    return [identifier isEqualToString:@"NSToolbarSeparatorItem"];
}

static double PearsToolbarItemWidth(NSToolbarItem *item)
{
    NSString *identifier = item.itemIdentifier;
    if ([item isKindOfClass:[NSToolbarItemGroup class]]) {
        NSToolbarItemGroup *group = (NSToolbarItemGroup *)item;
        if (group.subitems.count > 0) {
            double total = 0.0;
            for (NSToolbarItem *subitem in group.subitems)
                total += PearsToolbarItemWidth(subitem);
            return total;
        }
        if (group.selectedIndex >= 0 &&
            (NSUInteger)group.selectedIndex < group.subitems.count)
            return PearsToolbarItemWidth(group.subitems[(NSUInteger)group.selectedIndex]);
        if (group.subitems.count > 0) {
            double widest = 0.0;
            for (NSToolbarItem *subitem in group.subitems)
                widest = fmax(widest, PearsToolbarItemWidth(subitem));
            return widest;
        }
    }
    if (PearsToolbarIdentifierIsFlexibleSpace(identifier))
        return item.minSize.width;
    if (PearsToolbarIdentifierIsFixedSpace(identifier))
        return fmax(24.0, item.minSize.width);
    if (PearsToolbarIdentifierIsSeparator(identifier))
        return fmax(1.0, item.minSize.width);

    double width = item.view != nil ? NSWidth(item.view.frame) : 0.0;
    SEL searchWidthSelector =
        @selector(preferredWidthForSearchFieldRepresentation);
    if ([item respondsToSelector:searchWidthSelector]) {
        double preferred = ((double (*)(id, SEL))objc_msgSend)(
            item, searchWidthSelector);
        if (isfinite(preferred) && preferred > 0.0)
            width = preferred;
    }
    if (!isfinite(width) || width <= 0.0) {
        NSString *label = item.label.length > 0 ? item.label : item.title;
        width = label.length > 0 ? (double)label.length * 7.0 + 28.0 : 32.0;
        if (item.image != nil && width < 32.0)
            width = 32.0;
    }
    NSSize minimum = item.minSize;
    NSSize maximum = item.maxSize;
    if (isfinite(maximum.width) && maximum.width > 0.0 && maximum.width < width)
        width = maximum.width;
    if (isfinite(minimum.width) && minimum.width > width)
        width = minimum.width;
    return fmax(0.0, width);
}

static double PearsToolbarControlScale(NSToolbar *toolbar)
{
    // Tahoe's regular and small control sizes retain item dimensions; large
    // mode expands them without changing the public item-size constraints.
    switch (toolbar.sizeMode) {
        case 2: return 1.25;
        case 1: return 1.0;
        default: return 1.0;
    }
}

@protocol PearsToolbarValidation
- (BOOL)validateToolbarItem:(NSToolbarItem *)item;
- (BOOL)validateUserInterfaceItem:(id)item;
@end

static NSMapTable *PearsToolbarTargets(void)
{
    @synchronized ([NSToolbarItem class]) {
        if (PearsToolbarItemTargets == nil)
            PearsToolbarItemTargets = [NSMapTable weakToWeakObjectsMapTable];
        return PearsToolbarItemTargets;
    }
}

static id PearsToolbarDelegateCall(NSToolbar *toolbar, SEL selector)
{
    id delegate = toolbar.delegate;
    if (delegate == nil || ![delegate respondsToSelector:selector])
        return nil;
    id<NSToolbarDelegate> typedDelegate = delegate;
    if (selector == @selector(toolbarAllowedItemIdentifiers:))
        return [typedDelegate toolbarAllowedItemIdentifiers:toolbar];
    if (selector == @selector(toolbarDefaultItemIdentifiers:))
        return [typedDelegate toolbarDefaultItemIdentifiers:toolbar];
    if (selector == @selector(toolbarSelectableItemIdentifiers:))
        return [typedDelegate toolbarSelectableItemIdentifiers:toolbar];
    return nil;
}

static BOOL PearsToolbarDelegateAllows(NSToolbar *toolbar, NSString *identifier,
                                       long long index)
{
    id delegate = toolbar.delegate;
    if (delegate == nil)
        return YES;
    SEL canInsert = @selector(toolbar:itemIdentifier:canBeInsertedAtIndex:);
    if ([delegate respondsToSelector:canInsert]) {
        id<NSToolbarDelegate> typedDelegate = delegate;
        if (![typedDelegate toolbar:toolbar itemIdentifier:identifier
                 canBeInsertedAtIndex:(NSInteger)index])
            return NO;
    }
    NSArray *allowed = PearsToolbarDelegateCall(
        toolbar, @selector(toolbarAllowedItemIdentifiers:));
    // A delegate that implements the allowed-identifiers contract owns the
    // insertion surface. Treat a malformed answer as an empty allow-list
    // instead of silently making every identifier insertable.
    if (delegate != nil &&
        [delegate respondsToSelector:
            @selector(toolbarAllowedItemIdentifiers:)]) {
        if (![allowed isKindOfClass:[NSArray class]])
            return NO;
        for (id allowedIdentifier in allowed)
            if (![allowedIdentifier isKindOfClass:[NSString class]])
                return NO;
        return [allowed containsObject:identifier];
    }
    return YES;
}

static NSToolbarItem *PearsToolbarItemForIdentifier(NSToolbar *toolbar,
                                                     NSString *identifier,
                                                     BOOL willBeInserted)
{
    id delegate = toolbar.delegate;
    SEL factory = @selector(toolbar:itemForItemIdentifier:willBeInsertedIntoToolbar:);
    if (delegate != nil && [delegate respondsToSelector:factory]) {
        id<NSToolbarDelegate> typedDelegate = delegate;
        id item = [typedDelegate toolbar:toolbar itemForItemIdentifier:identifier
            willBeInsertedIntoToolbar:willBeInserted];
        if ([item isKindOfClass:[NSToolbarItem class]]) {
            NSToolbarItem *toolbarItem = item;
            if ([toolbarItem.itemIdentifier isEqualToString:identifier])
                return toolbarItem;
        }
    }
    return [[NSToolbarItem alloc] initWithItemIdentifier:identifier];
}

static NSToolbarItem *PearsToolbarExistingItem(NSToolbar *toolbar,
                                                NSString *identifier)
{
    NSArray *identifiers = toolbar.itemIdentifiers;
    NSUInteger index = [identifiers indexOfObject:identifier];
    NSArray *items = toolbar.items;
    if (index == NSNotFound || index >= items.count)
        return nil;
    return [items objectAtIndex:index];
}

static void PearsToolbarNotifyDelegate(NSToolbar *toolbar, SEL selector,
                                       NSString *name, NSToolbarItem *item)
{
    id delegate = toolbar.delegate;
    if (delegate == nil || ![delegate respondsToSelector:selector])
        return;
    NSNotification *notification = [NSNotification
        notificationWithName:name
                      object:toolbar
                    userInfo:@{ @"item": item }];
    [[NSNotificationCenter defaultCenter] postNotification:notification];
    if (selector == @selector(toolbarWillAddItem:))
        [(id<NSToolbarDelegate>)delegate toolbarWillAddItem:notification];
    else if (selector == @selector(toolbarDidRemoveItem:))
        [(id<NSToolbarDelegate>)delegate toolbarDidRemoveItem:notification];
}

static NSMenuItem *PearsToolbarCopyMenuItem(NSMenuItem *source,
                                             id representedObject,
                                             NSUInteger depth)
{
    if (source == nil)
        return nil;
    if (source.separatorItem)
        return [NSMenuItem separatorItem];
    NSMenuItem *copy = [[NSMenuItem alloc] initWithTitle:source.title ?: @""
        action:source.action keyEquivalent:source.keyEquivalent ?: @""];
    copy.target = source.target;
    copy.tag = source.tag;
    copy.state = source.state;
    copy.indentationLevel = source.indentationLevel;
    copy.hidden = source.hidden;
    copy.alternate = source.alternate;
    copy.keyEquivalentModifierMask = source.keyEquivalentModifierMask;
    copy.representedObject = representedObject ?: source.representedObject;
    [copy setEnabled:source.isEnabled];

    // Clone nested menus so the overflow copy does not steal an existing
    // submenu from the toolbar item's custom representation.
    if (depth < 16 && source.submenu != nil) {
        NSMenu *submenu = [[NSMenu alloc] initWithTitle:source.submenu.title ?: @""];
        for (NSMenuItem *child in source.submenu.itemArray) {
            NSMenuItem *childCopy = PearsToolbarCopyMenuItem(child, nil,
                                                              depth + 1);
            if (childCopy != nil)
                [submenu addItem:childCopy];
        }
        copy.submenu = submenu;
    }
    return copy;
}

@interface PearsToolbarSeparatorView : NSView
@end
@implementation PearsToolbarSeparatorView
- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    [[NSColor grayColor] setFill];
    NSRect line = NSMakeRect(NSMidX(self.bounds), NSMinY(self.bounds) + 4.0,
                             1.0, fmax(0.0, NSHeight(self.bounds) - 8.0));
    NSRectFill(line);
}
@end

static NSView *PearsToolbarViewForItem(NSToolbarItem *item)
{
    NSString *identifier = item.itemIdentifier;
    if (PearsToolbarIdentifierIsFlexibleSpace(identifier) ||
        PearsToolbarIdentifierIsFixedSpace(identifier))
        return nil;
    if (PearsToolbarIdentifierIsSeparator(identifier)) {
        NSView *separator = objc_getAssociatedObject(item,
            &PearsToolbarItemGeneratedViewKey);
        if (separator == nil) {
            separator = [[PearsToolbarSeparatorView alloc] initWithFrame:NSZeroRect];
            objc_setAssociatedObject(item, &PearsToolbarItemGeneratedViewKey,
                                     separator, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return separator;
    }
    if ([item isKindOfClass:[NSToolbarItemGroup class]]) {
        PearsToolbarGroupView *groupView = objc_getAssociatedObject(item,
            &PearsToolbarItemGeneratedViewKey);
        if (groupView == nil) {
            groupView = [[PearsToolbarGroupView alloc] initWithFrame:NSZeroRect];
            objc_setAssociatedObject(item, &PearsToolbarItemGeneratedViewKey,
                                     groupView, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        [groupView setGroup:(NSToolbarItemGroup *)item];
        return groupView;
    }
    if (item.view != nil)
        return item.view;

    NSButton *button = objc_getAssociatedObject(item,
        &PearsToolbarItemGeneratedViewKey);
    if (button == nil) {
        button = [[NSButton alloc] initWithFrame:NSZeroRect];
        button.bezelStyle = NSBezelStyleToolbar;
        if ([item respondsToSelector:@selector(beginSearchInteraction)]) {
            // Search items without an installed field use a compact, distinct
            // button representation that enters the search interaction.
            button.target = item;
            button.action = @selector(beginSearchInteraction);
        } else {
            button.target = item.target;
            button.action = item.action;
        }
        objc_setAssociatedObject(item, &PearsToolbarItemGeneratedViewKey,
                                 button, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    button.title = item.label.length > 0 ? item.label : (item.title ?: @"");
    button.image = item.image;
    button.enabled = item.isEnabled;
    if ([item respondsToSelector:@selector(beginSearchInteraction)]) {
        button.target = item;
        button.action = @selector(beginSearchInteraction);
        button.image = nil;
    } else {
        button.target = item.target;
        button.action = item.action;
    }
    button.toolTip = item.toolTip;
    return button;
}

@implementation PearsToolbarView
- (BOOL)isFlipped { return YES; }
- (void)setToolbar:(NSToolbar *)toolbar
{
    _toolbar = toolbar;
    [self layoutToolbar];
}
- (id)accessibilityRoleAttribute { return NSAccessibilityToolbarRole; }
- (id)accessibilityOverflowButtonAttribute
{
    return _overflowButton != nil && _toolbar.pearsHasOverflowItems ?
        _overflowButton : nil;
}
- (signed char)accessibilityIsOverflowButtonAttributeSettable { return 0; }
- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    [[NSColor windowBackgroundColor] setFill];
    NSRectFill(self.bounds);
    [[NSColor grayColor] setStroke];
    NSRect bottom = NSMakeRect(NSMinX(self.bounds), NSMaxY(self.bounds) - 1.0,
                               NSWidth(self.bounds), 1.0);
    NSRectFill(bottom);
}
- (void)showOverflowMenu:(id)sender
{
    (void)sender;
    NSToolbar *toolbar = _toolbar;
    if (toolbar == nil || !toolbar.pearsHasOverflowItems || self.window == nil)
        return;
    NSMenu *menu = [toolbar pearsOverflowMenu];
    if (menu.numberOfItems == 0)
        return;
    NSPoint anchor = NSMakePoint(NSMaxX(_overflowButton.frame),
                                 NSMinY(_overflowButton.frame));
    (void)[menu popUpMenuPositioningItem:nil atLocation:anchor inView:self];
}
- (void)layoutToolbar
{
    NSToolbar *toolbar = _toolbar;
    NSArray *visibleItems = toolbar.visibleItems ?: @[];
    double controlScale = PearsToolbarControlScale(toolbar);
    // Icon-only mode suppresses generated button labels. Custom views remain
    // owned and rendered as supplied by their NSToolbarItem.
    BOOL labelsVisible = toolbar.displayMode != 1;
    BOOL hasOverflow = toolbar.pearsClippedItems.count != 0;
    const double overflowButtonWidth = 30.0;
    double layoutWidth = fmax(0.0, NSWidth(self.bounds) -
        (hasOverflow ? overflowButtonWidth : 0.0));
    NSMutableArray *wantedViews = [[NSMutableArray alloc] init];
    double usedWidth = 0.0;
    NSUInteger flexibleCount = 0;
    for (NSToolbarItem *item in visibleItems) {
        if (PearsToolbarIdentifierIsFlexibleSpace(item.itemIdentifier)) {
            flexibleCount++;
            usedWidth += fmax(0.0, item.minSize.width);
        } else {
            usedWidth += PearsToolbarItemWidth(item) * controlScale;
        }
    }
    double remaining = fmax(0.0, layoutWidth - usedWidth);
    double sharedFlexibleWidth = flexibleCount == 0 ? 0.0 :
        remaining / (double)flexibleCount;
    double x = 0.0;
    for (NSToolbarItem *item in visibleItems) {
        NSString *identifier = item.itemIdentifier;
        SEL configureSelector =
            @selector(configureForDisplayMode:andSizeMode:);
        if ([item respondsToSelector:configureSelector])
            ((void (*)(id, SEL, unsigned long long, unsigned long long))
                objc_msgSend)(item, configureSelector, toolbar.displayMode,
                              toolbar.sizeMode);
        double width = PearsToolbarItemWidth(item) * controlScale;
        if (PearsToolbarIdentifierIsFlexibleSpace(identifier)) {
            double minimumWidth = fmax(0.0, item.minSize.width);
            width = minimumWidth + sharedFlexibleWidth;
            if (item.maxSize.width > 0.0 && isfinite(item.maxSize.width))
                width = fmax(minimumWidth, fmin(width, item.maxSize.width));
        } else if (PearsToolbarIdentifierIsFixedSpace(identifier)) {
            width = fmax(24.0, item.minSize.width) * controlScale;
        }
        NSView *view = PearsToolbarViewForItem(item);
        if (view != nil) {
            double requestedHeight = NSHeight(view.frame);
            if (!isfinite(requestedHeight) || requestedHeight <= 0.0)
                requestedHeight = 24.0;
            double height = fmin(NSHeight(self.bounds),
                                 requestedHeight * controlScale);
            if ([view isKindOfClass:[NSButton class]]) {
                NSButton *button = (NSButton *)view;
                NSToolbarItem *displayItem = item;
                NSString *fullTitle = displayItem.label.length > 0 ?
                    displayItem.label : (displayItem.title ?: item.title ?: @"");
                // Tahoe's public modes are icon-only (1), icon-and-label (2),
                // and label-only (3). Keep custom views untouched.
                button.title = labelsVisible ? fullTitle : @"";
                if (toolbar.displayMode == 3)
                    button.image = nil;
                else if ((toolbar.displayMode == 1 || toolbar.displayMode == 2) &&
                         ![item respondsToSelector:
                             @selector(beginSearchInteraction)])
                    button.image = displayItem.image;
                button.toolTip = item.toolTip;
            }
            NSSize minimum = item.minSize;
            NSSize maximum = item.maxSize;
            if (minimum.height > 0.0)
                height = fmax(height, minimum.height * controlScale);
            if (maximum.height > 0.0)
                height = fmin(height, maximum.height * controlScale);
            double y = (NSHeight(self.bounds) - height) * 0.5;
            view.frame = NSMakeRect(x, y, width, height);
            if ([view isKindOfClass:[PearsToolbarGroupView class]])
                [(PearsToolbarGroupView *)view
                    configureForDisplayMode:toolbar.displayMode];
            [wantedViews addObject:view];
        }
        x += width;
    }
    if (hasOverflow) {
        if (_overflowButton == nil) {
            _overflowButton = [[PearsToolbarOverflowButton alloc]
                initWithFrame:NSZeroRect];
            _overflowButton.bezelStyle = NSBezelStyleToolbar;
            _overflowButton.title = @"…";
            _overflowButton.target = self;
            _overflowButton.action = @selector(showOverflowMenu:);
        }
        double height = fmin(NSHeight(self.bounds), 24.0);
        _overflowButton.frame = NSMakeRect(
            fmax(0.0, NSWidth(self.bounds) - overflowButtonWidth),
            (NSHeight(self.bounds) - height) * 0.5,
            fmin(overflowButtonWidth, NSWidth(self.bounds)), height);
        [wantedViews addObject:_overflowButton];
    }
    NSArray *currentViews = [self.subviews copy];
    BOOL unchanged = currentViews.count == wantedViews.count;
    if (unchanged) {
        for (NSUInteger index = 0; index < currentViews.count; index++) {
            if (currentViews[index] != wantedViews[index]) {
                unchanged = NO;
                break;
            }
        }
    }
    if (!unchanged) {
        for (NSView *view in currentViews)
            [view removeFromSuperview];
        for (NSView *view in wantedViews)
            [self addSubview:view];
    }
    // The visible subview order is also the keyboard traversal order. Keep
    // clipped items out of the loop and expose the overflow control last.
    for (NSUInteger index = 0; index < wantedViews.count; index++) {
        NSView *view = wantedViews[index];
        NSView *next = index + 1 < wantedViews.count ?
            wantedViews[index + 1] : nil;
        [view setNextKeyView:next];
    }
    [self setNeedsDisplay:YES];
}
@end

@interface PearsToolbarCustomizationPanel : NSPanel
@property (nonatomic, weak) NSToolbar *targetToolbar;
- (instancetype)initWithToolbar:(NSToolbar *)toolbar;
- (void)rebuildItems;
- (NSView *)firstFocusableControl;
- (NSView *)focusControlForIdentifier:(NSString *)identifier;
- (void)toggleItem:(id)sender;
- (void)finishCustomization:(id)sender;
- (void)moveCustomizationItem:(id)sender event:(id)event;
@end

@interface PearsToolbarCustomizationButton : NSButton
@end
@implementation PearsToolbarCustomizationButton
- (void)mouseDragged:(NSEvent *)event
{
    id owner = objc_getAssociatedObject(
        self, &PearsToolbarCustomizationOwnerKey);
    if ([owner respondsToSelector:@selector(moveCustomizationItem:event:)])
        [owner moveCustomizationItem:self event:event];
}
@end

@implementation PearsToolbarCustomizationPanel
- (instancetype)initWithToolbar:(NSToolbar *)toolbar
{
    NSArray *allowed = toolbar._allowedItemIdentifiers ?: @[];
    double height = fmax(88.0, (double)allowed.count * 36.0 + 52.0);
    self = [super initWithContentRect:NSMakeRect(0.0, 0.0, 420.0, height)
                            styleMask:NSWindowStyleMaskTitled
                              backing:NSBackingStoreBuffered defer:NO];
    if (self != nil) {
        _targetToolbar = toolbar;
        self.title = @"Customize Toolbar";
        [self rebuildItems];
    }
    return self;
}
- (void)rebuildItems
{
    NSView *content = self.contentView;
    if (content == nil)
        return;
    for (NSView *view in [content.subviews copy]) {
        [view setNextKeyView:nil];
        [view removeFromSuperview];
    }

    NSToolbar *toolbar = self.targetToolbar;
    if (toolbar == nil)
        return;
    NSArray *identifiers = toolbar._allowedItemIdentifiers ?: @[];
    NSMutableArray<NSView *> *focusOrder = [[NSMutableArray alloc] init];
    double y = NSHeight(content.bounds) - 44.0;
    NSUInteger row = 0;
    for (id value in identifiers) {
        if (![value isKindOfClass:[NSString class]])
            continue;
        NSString *identifier = value;
        NSToolbarItem *item = PearsToolbarItemForIdentifier(toolbar, identifier, NO);
        NSString *label = item.paletteLabel.length > 0 ? item.paletteLabel :
            (item.label.length > 0 ? item.label :
             (item.title.length > 0 ? item.title : identifier));
        BOOL present = [toolbar.itemIdentifiers containsObject:identifier];
        NSString *buttonTitle = [NSString stringWithFormat:@"%@: %@",
            present ? @"Remove" : @"Add", label ?: identifier];
        NSButton *button = [[PearsToolbarCustomizationButton alloc]
            initWithFrame:NSMakeRect(16.0, y - (double)row * 36.0,
                                    NSWidth(content.bounds) - 32.0, 30.0)];
        button.title = buttonTitle;
        button.bezelStyle = NSBezelStyleRounded;
        button.target = self;
        button.action = @selector(toggleItem:);
        objc_setAssociatedObject(button, &PearsToolbarCustomizationIdentifierKey,
                                 identifier, OBJC_ASSOCIATION_COPY_NONATOMIC);
        objc_setAssociatedObject(button, &PearsToolbarCustomizationOwnerKey,
                                 self, OBJC_ASSOCIATION_ASSIGN);
        [content addSubview:button];
        [focusOrder addObject:button];
        row++;
    }

    NSButton *done = [[NSButton alloc]
        initWithFrame:NSMakeRect(NSWidth(content.bounds) - 100.0, 8.0,
                                 84.0, 30.0)];
    done.title = @"Done";
    done.bezelStyle = NSBezelStyleRounded;
    done.target = self;
    done.action = @selector(finishCustomization:);
    [content addSubview:done];
    [focusOrder addObject:done];

    for (NSUInteger index = 0; index < focusOrder.count; index++) {
        NSView *current = focusOrder[index];
        NSView *next = focusOrder[(index + 1) % focusOrder.count];
        [current setNextKeyView:next];
    }
}
- (NSView *)firstFocusableControl
{
    for (NSView *view in self.contentView.subviews)
        if ([view acceptsFirstResponder])
            return view;
    return nil;
}
- (NSView *)focusControlForIdentifier:(NSString *)identifier
{
    if (identifier.length > 0) {
        for (NSView *view in self.contentView.subviews) {
            NSString *candidate = objc_getAssociatedObject(
                view, &PearsToolbarCustomizationIdentifierKey);
            if ([candidate isEqualToString:identifier] &&
                [view acceptsFirstResponder])
                return view;
        }
    }
    return self.contentView.subviews.lastObject;
}
- (void)toggleItem:(id)sender
{
    NSString *identifier = objc_getAssociatedObject(
        sender, &PearsToolbarCustomizationIdentifierKey);
    NSToolbar *toolbar = self.targetToolbar;
    if (identifier.length == 0 || toolbar == nil)
        return;
    NSUInteger index = [toolbar.itemIdentifiers indexOfObject:identifier];
    if (index == NSNotFound)
        [toolbar insertItemWithItemIdentifier:identifier
                                      atIndex:(long long)toolbar.items.count];
    else
        [toolbar removeItemWithItemIdentifier:identifier];
    [self rebuildItems];
    NSView *updatedControl = [self focusControlForIdentifier:identifier];
    if (updatedControl != nil)
        (void)[self makeFirstResponder:updatedControl];
}
- (void)finishCustomization:(id)sender
{
    (void)sender;
    [self close];
}
- (void)moveCustomizationItem:(id)sender event:(NSEvent *)event
{
    NSToolbar *toolbar = self.targetToolbar;
    NSString *identifier = objc_getAssociatedObject(
        sender, &PearsToolbarCustomizationIdentifierKey);
    if (toolbar == nil || identifier.length == 0 ||
        ![toolbar.itemIdentifiers containsObject:identifier] ||
        self.contentView.subviews.count < 2)
        return;
    NSPoint screenPoint = [self convertPointToScreen:event.locationInWindow];
    NSPoint panelPoint = [self convertPointFromScreen:screenPoint];
    NSPoint contentPoint = [self.contentView convertPoint:panelPoint fromView:nil];
    NSArray *controls = self.contentView.subviews;
    NSUInteger destination = 0;
    for (NSView *control in controls) {
        NSString *candidate = objc_getAssociatedObject(
            control, &PearsToolbarCustomizationIdentifierKey);
        if (candidate == nil)
            continue;
        if (contentPoint.y < NSMidY(control.frame))
            break;
        if ([toolbar.itemIdentifiers containsObject:candidate])
            destination++;
    }
    NSMutableArray *identifiers = [toolbar.itemIdentifiers mutableCopy];
    NSUInteger source = [identifiers indexOfObject:identifier];
    if (source == NSNotFound || identifiers.count == 0)
        return;
    if (destination > identifiers.count)
        destination = identifiers.count;
    [identifiers removeObjectAtIndex:source];
    if (destination > source)
        destination--;
    if (destination > identifiers.count)
        destination = identifiers.count;
    if (destination == source)
        return;
    [identifiers insertObject:identifier atIndex:destination];
    toolbar.itemIdentifiers = identifiers;
}
- (void)close
{
    NSToolbar *toolbar = self.targetToolbar;
    if (toolbar != nil)
        [toolbar pearsCustomizationPanelDidClose:self];
    self.targetToolbar = nil;
    [super close];
}
@end

@implementation NSToolbar
- (instancetype)initWithIdentifier:(NSString *)identifier
{
    self = [super init];
    if (self) {
        _toolbarIdentifier = [identifier copy];
        _currentItems = [[NSMutableArray alloc] init];
        _currentItemIdentifiers = [[NSMutableArray alloc] init];
        _tbFlags.prefersToBeShown = 1;
    }
    return self;
}
- (NSString *)identifier { return _toolbarIdentifier; }
- (id)delegate { return _delegate; }
- (void)setDelegate:(id)delegate
{
    _delegate = delegate;
    SEL selector = @selector(toolbarImmovableItemIdentifiers:);
    id identifiers = [delegate respondsToSelector:selector] ?
        [(id<NSToolbarDelegate>)delegate toolbarImmovableItemIdentifiers:self] :
        nil;
    _immovableItemIdentifiers =
        [identifiers isKindOfClass:[NSSet class]] ? [identifiers copy] : nil;
}
- (NSArray *)items { return [_currentItems copy]; }
- (NSArray *)itemIdentifiers { return [_currentItemIdentifiers copy]; }
- (void)setItemIdentifiers:(NSArray *)identifiers
{
    // Treat the property-list boundary as untrusted: malformed entries must
    // not reach delegate policy or the item factory.
    NSMutableArray *validatedIdentifiers = [[NSMutableArray alloc] init];
    for (id identifier in [identifiers isKindOfClass:[NSArray class]] ?
                          identifiers : @[]) {
        if (![identifier isKindOfClass:[NSString class]] ||
            [(NSString *)identifier length] == 0 ||
            [validatedIdentifiers containsObject:identifier])
            continue;
        [validatedIdentifiers addObject:[identifier copy]];
    }
    // Preserve item instances when the requested order changes.
    for (long long index = (long long)_currentItemIdentifiers.count - 1;
         index >= 0; index--) {
        NSString *current =
            [_currentItemIdentifiers objectAtIndex:(NSUInteger)index];
        if (![validatedIdentifiers containsObject:current])
            [self removeItemAtIndex:index];
    }
    for (NSUInteger targetIndex = 0; targetIndex < validatedIdentifiers.count;
         targetIndex++) {
        NSString *identifier = [validatedIdentifiers objectAtIndex:targetIndex];
        NSUInteger currentIndex = [_currentItemIdentifiers
            indexOfObject:identifier];
        if (currentIndex == NSNotFound) {
            [self insertItemWithItemIdentifier:identifier
                                       atIndex:(long long)targetIndex];
        } else if (currentIndex != targetIndex) {
            NSToolbarItem *item =
                [_currentItems objectAtIndex:currentIndex];
            [_currentItems removeObjectAtIndex:currentIndex];
            [_currentItemIdentifiers removeObjectAtIndex:currentIndex];
            [_currentItems insertObject:item atIndex:targetIndex];
            [_currentItemIdentifiers insertObject:identifier atIndex:targetIndex];
            [self pearsToolbarItemsDidChange];
        }
    }
    PearsToolbarSaveIfNeeded(self);
}
- (NSString *)selectedItemIdentifier { return _selectedItemIdentifier; }
- (void)setSelectedItemIdentifier:(NSString *)identifier
{
    // Tahoe ignores non-nil identifiers that the delegate cannot select.
    if (!PearsToolbarCanSelectIdentifier(self, identifier))
        return;
    // Once allowed, selection still has to correspond to the displayed
    // selectable set; hidden and overflow-clipped items aren't selected.
    NSString *selection =
        PearsToolbarContainsVisibleSelectableIdentifier(self, identifier) ?
            identifier : nil;
    if ((_selectedItemIdentifier == selection) ||
        [_selectedItemIdentifier isEqualToString:selection])
        return;
    _selectedItemIdentifier = [selection copy];
    PearsToolbarSaveIfNeeded(self);
}
- (signed char)allowsUserCustomization
{
    return (signed char)_tbFlags.allowsUserCustomization;
}
- (void)setAllowsUserCustomization:(signed char)enabled
{
    _tbFlags.allowsUserCustomization = enabled != 0;
}
- (signed char)allowsDisplayModeCustomization
{
    return (signed char)_tbFlags.allowsDisplayModeCustomization;
}
- (void)setAllowsDisplayModeCustomization:(signed char)enabled
{
    _tbFlags.allowsDisplayModeCustomization = enabled != 0;
}
- (signed char)isVisible
{
    return _tbFlags.prefersToBeShown;
}
- (void)setVisible:(signed char)visible
{
    BOOL shouldShow = visible != 0;
    if (_tbFlags.prefersToBeShown == shouldShow)
        return;
    _tbFlags.prefersToBeShown = shouldShow;
    [self pearsToolbarItemsDidChange];
}
- (NSToolbarDisplayMode)displayMode
{
    return (NSToolbarDisplayMode)_tbFlags.displayMode;
}
- (void)setDisplayMode:(NSToolbarDisplayMode)mode
{
    if (mode > 3)
        return;
    if (mode == 0)
        mode = 1;
    if (_tbFlags.displayMode == mode)
        return;
    _tbFlags.displayMode = (unsigned int)mode;
    [self pearsToolbarItemsDidChange];
}
- (NSToolbarSizeMode)sizeMode
{
    return (NSToolbarSizeMode)_tbFlags.sizeMode;
}
- (void)setSizeMode:(NSToolbarSizeMode)mode
{
    if (mode > 2)
        return;
    unsigned int normalizedMode = (unsigned int)(mode == 0 ? 1 : mode);
    if (_tbFlags.sizeMode == normalizedMode)
        return;
    _tbFlags.sizeMode = normalizedMode;
    [self pearsToolbarItemsDidChange];
}
- (signed char)customizationPaletteIsRunning
{
    return (signed char)_tbFlags.customizationPanelIsRunning;
}
- (void)runCustomizationPalette:(id)sender
{
    if (!_tbFlags.allowsUserCustomization ||
        _tbFlags.customizationPanelIsRunning)
        return;
    PearsToolbarCustomizationPanel *panel =
        [[PearsToolbarCustomizationPanel alloc] initWithToolbar:self];
    if (panel == nil)
        return;
    _configPanel = (NSToolbarConfigPanel *)panel;
    _tbFlags.customizationPanelIsRunning = 1;
    [panel makeKeyAndOrderFront:sender];
    NSView *firstControl = [panel firstFocusableControl];
    if (firstControl != nil)
        (void)[panel makeFirstResponder:firstControl];
}
- (void)pearsCustomizationPanelDidClose:(id)panel
{
    if ((id)_configPanel != panel)
        return;
    _configPanel = nil;
    _tbFlags.customizationPanelIsRunning = 0;
}
- (signed char)autosavesConfiguration
{
    return (signed char)_tbFlags.autosavesUsingIdentifier;
}
- (void)setAutosavesConfiguration:(signed char)enabled
{
    BOOL shouldSave = enabled != 0;
    if (_tbFlags.autosavesUsingIdentifier == shouldSave)
        return;
    _tbFlags.autosavesUsingIdentifier = shouldSave;
    PearsToolbarObserveDefaults(self, shouldSave);
    if (!shouldSave)
        return;
    if (![self setConfigurationUsingName:self.identifier])
        [self saveConfigurationUsingName:self.identifier];
}
- (NSString *)_configurationAutosaveName
{
    return self.identifier;
}
- (NSDictionary *)configurationDictionary
{
    NSMutableDictionary *configuration = [NSMutableDictionary dictionary];
    configuration[@"itemIdentifiers"] = self.itemIdentifiers;
    if (PearsToolbarCanSelectIdentifier(self, _selectedItemIdentifier))
        configuration[@"selectedItemIdentifier"] = _selectedItemIdentifier;
    return [configuration copy];
}
- (void)saveConfigurationUsingName:(NSString *)name
{
    NSString *key = PearsToolbarConfigurationDefaultsKey(name);
    if (key == nil)
        return;
    [[NSUserDefaults standardUserDefaults] setObject:self.configurationDictionary
                                               forKey:key];
}
- (signed char)setConfigurationUsingName:(NSString *)name
{
    NSString *key = PearsToolbarConfigurationDefaultsKey(name);
    NSDictionary *configuration = key == nil ? nil :
        [[NSUserDefaults standardUserDefaults] dictionaryForKey:key];
    NSArray *identifiers = configuration[@"itemIdentifiers"];
    if (![identifiers isKindOfClass:[NSArray class]])
        return 0;
    for (id identifier in identifiers)
        if (![identifier isKindOfClass:[NSString class]])
            return 0;

    NSArray *previousIdentifiers = self.itemIdentifiers;
    NSString *previousSelection = [_selectedItemIdentifier copy];
    objc_setAssociatedObject(self, &PearsToolbarApplyingConfigurationKey, @YES,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    @try {
        self.itemIdentifiers = identifiers;
        // Delegate insertion policy can reject an otherwise well-formed
        // persisted identifier. Do not claim a complete restore in that case.
        if (![self.itemIdentifiers isEqualToArray:identifiers]) {
            self.itemIdentifiers = previousIdentifiers;
            _selectedItemIdentifier = previousSelection;
            return 0;
        }
        id selectedIdentifier = configuration[@"selectedItemIdentifier"];
        NSString *selection =
            [selectedIdentifier isKindOfClass:[NSString class]] &&
            PearsToolbarCanSelectIdentifier(self, selectedIdentifier) ?
                selectedIdentifier : nil;
        _selectedItemIdentifier = [selection copy];
        return 1;
    } @finally {
        objc_setAssociatedObject(self, &PearsToolbarApplyingConfigurationKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}
- (NSArray *)visibleItems
{
    NSMutableArray *visible = [[NSMutableArray alloc] init];
    NSMutableArray *clipped = [[NSMutableArray alloc] init];
    for (NSToolbarItem *item in _currentItems)
        if (!item.isHidden)
            [visible addObject:item];

    NSNumber *availableWidthValue = objc_getAssociatedObject(
        self, &PearsToolbarAvailableWidthKey);
    double availableWidth = availableWidthValue == nil ? INFINITY :
        availableWidthValue.doubleValue;
    if (isfinite(availableWidth)) {
        double controlScale = PearsToolbarControlScale(self);
        while (visible.count > 0) {
            double usedWidth = 0.0;
            for (NSToolbarItem *item in visible) {
                double itemWidth = PearsToolbarItemWidth(item);
                if (PearsToolbarIdentifierIsFlexibleSpace(item.itemIdentifier))
                    itemWidth = fmax(itemWidth, 24.0);
                usedWidth += itemWidth * controlScale;
            }
            double targetWidth = clipped.count == 0 ? availableWidth :
                fmax(0.0, availableWidth - 30.0);
            if (usedWidth <= targetWidth)
                break;

            NSUInteger candidateIndex = NSNotFound;
            long long lowestPriority = LLONG_MAX;
            for (NSUInteger index = 0; index < visible.count; index++) {
                NSToolbarItem *item = [visible objectAtIndex:index];
                if (PearsToolbarIdentifierIsFlexibleSpace(item.itemIdentifier) ||
                    PearsToolbarIdentifierIsFixedSpace(item.itemIdentifier) ||
                    PearsToolbarIdentifierIsSeparator(item.itemIdentifier))
                    continue;
                long long priority = item.visibilityPriority;
                if (candidateIndex == NSNotFound || priority < lowestPriority ||
                    (priority == lowestPriority && index > candidateIndex)) {
                    candidateIndex = index;
                    lowestPriority = priority;
                }
            }
            if (candidateIndex == NSNotFound)
                candidateIndex = visible.count - 1;
            [clipped addObject:[visible objectAtIndex:candidateIndex]];
            [visible removeObjectAtIndex:candidateIndex];
        }
    }
    if (clipped.count > 1) {
        NSMutableArray *orderedClipped = [[NSMutableArray alloc] init];
        for (NSToolbarItem *item in _currentItems)
            if ([clipped containsObject:item])
                [orderedClipped addObject:item];
        clipped = orderedClipped;
    }
    objc_setAssociatedObject(self, &PearsToolbarClippedItemsKey, [clipped copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return [visible copy];
}
- (void)pearsSetAvailableWidth:(double)width
{
    if (isnan(width) || width < 0.0) {
        objc_setAssociatedObject(self, &PearsToolbarAvailableWidthKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }
    NSNumber *previousWidth = objc_getAssociatedObject(
        self, &PearsToolbarAvailableWidthKey);
    objc_setAssociatedObject(self, &PearsToolbarAvailableWidthKey, @(width),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [(PearsToolbarView *)_toolbarView layoutToolbar];
    // NSWindow also enters this method while relaying out. Notify only when
    // the effective width changed; its second pass then becomes a no-op.
    if ((previousWidth == nil || previousWidth.doubleValue != width) &&
        _toolbarView != nil) {
        NSWindow *window = ((PearsToolbarLogicalWindow *)objc_getAssociatedObject(
            self, &PearsToolbarLogicalWindowKey)).window;
        if ([window respondsToSelector:@selector(pearsToolbarDidChange)])
            [window pearsToolbarDidChange];
    }
}
- (NSView *)pearsToolbarView
{
    if (_toolbarView == nil)
        _toolbarView = (NSToolbarView *)[[PearsToolbarView alloc] initWithFrame:NSZeroRect];
    [(PearsToolbarView *)_toolbarView setToolbar:self];
    return (NSView *)_toolbarView;
}
- (void)pearsSetLogicalWindow:(NSWindow *)window
{
    PearsToolbarLogicalWindow *association = objc_getAssociatedObject(
        self, &PearsToolbarLogicalWindowKey);
    if (association == nil) {
        association = [[PearsToolbarLogicalWindow alloc] init];
        objc_setAssociatedObject(self, &PearsToolbarLogicalWindowKey, association,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    NSWindow *previousWindow = association.window;
    if (window != nil && previousWindow != nil && previousWindow != window &&
        previousWindow.toolbar == self)
        previousWindow.toolbar = nil;
    association.window = window;
}
- (double)pearsToolbarHeight
{
    double height = self.sizeMode == 2 ? 46.0 : 38.0;
    for (NSToolbarItem *item in self.visibleItems) {
        double itemHeight = fmax(NSHeight(item.view.frame), item.minSize.height);
        if (isfinite(itemHeight) && itemHeight > height - 8.0)
            height = itemHeight + 8.0;
    }
    return height;
}
- (void)pearsToolbarItemsDidChange
{
    if (_toolbarView != nil)
        [(PearsToolbarView *)_toolbarView layoutToolbar];
    NSWindow *window = ((PearsToolbarLogicalWindow *)objc_getAssociatedObject(
        self, &PearsToolbarLogicalWindowKey)).window;
    if ([window respondsToSelector:@selector(pearsToolbarDidChange)])
        [window pearsToolbarDidChange];
}
- (NSArray *)pearsClippedItems
{
    (void)self.visibleItems;
    return objc_getAssociatedObject(self, &PearsToolbarClippedItemsKey) ?: @[];
}
- (NSMenu *)pearsOverflowMenu
{
    // Validate clipped items before building their menu copies so enabled
    // state reflects the current target state rather than the last layout.
    [self validateVisibleItems];
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Toolbar Items"];
    for (NSToolbarItem *toolbarItem in self.pearsClippedItems) {
        NSString *identifier = toolbarItem.itemIdentifier;
        if (PearsToolbarIdentifierIsFlexibleSpace(identifier) ||
            PearsToolbarIdentifierIsFixedSpace(identifier))
            continue;
        if (PearsToolbarIdentifierIsSeparator(identifier)) {
            NSMenuItem *lastItem = menu.itemArray.lastObject;
            if (menu.numberOfItems > 0 &&
                !lastItem.separatorItem)
                [menu addItem:[NSMenuItem separatorItem]];
            continue;
        }
        NSMenuItem *representation =
            [toolbarItem _menuFormRepresentationForOverflowMenu];
        if (representation.isSeparatorItem) {
            NSMenuItem *lastItem = menu.itemArray.lastObject;
            if (menu.numberOfItems > 0 &&
                !lastItem.separatorItem)
                [menu addItem:[NSMenuItem separatorItem]];
            continue;
        }
        NSMenuItem *entry = PearsToolbarCopyMenuItem(representation,
                                                      toolbarItem, 0);
        if (entry == nil)
            continue;
        [entry setEnabled:toolbarItem.isEnabled && representation.isEnabled];
        [menu addItem:entry];
    }
    NSMenuItem *lastItem = menu.itemArray.lastObject;
    if (menu.numberOfItems > 0 && lastItem.separatorItem)
        [menu removeItemAtIndex:menu.numberOfItems - 1];
    return menu;
}
- (BOOL)pearsHasOverflowItems
{
    return self.pearsClippedItems.count != 0;
}
- (NSArray *)_allowedItemIdentifiers
{
    NSArray *identifiers = PearsToolbarDelegateCall(
        self, @selector(toolbarAllowedItemIdentifiers:));
    return [identifiers isKindOfClass:[NSArray class]] ? [identifiers copy] :
        [_currentItemIdentifiers copy];
}
- (NSArray *)_defaultItems
{
    NSArray *identifiers = PearsToolbarDelegateCall(
        self, @selector(toolbarDefaultItemIdentifiers:));
    if (![identifiers isKindOfClass:[NSArray class]])
        return [_currentItems copy];
    NSMutableArray *items = [[NSMutableArray alloc] init];
    for (id identifier in identifiers) {
        if (![identifier isKindOfClass:[NSString class]])
            continue;
        NSToolbarItem *item = PearsToolbarExistingItem(self, identifier) ?:
            PearsToolbarItemForIdentifier(self, identifier, NO);
        [items addObject:item];
    }
    return items;
}
- (NSArray *)_selectableItems
{
    NSArray *identifiers = PearsToolbarDelegateCall(
        self, @selector(toolbarSelectableItemIdentifiers:));
    if (![identifiers isKindOfClass:[NSArray class]])
        return [self visibleItems];
    NSMutableArray *items = [[NSMutableArray alloc] init];
    for (id identifier in identifiers) {
        if (![identifier isKindOfClass:[NSString class]])
            continue;
        NSToolbarItem *item = PearsToolbarExistingItem(self, identifier);
        if (item != nil)
            [items addObject:item];
    }
    return items;
}
- (void)insertItemWithItemIdentifier:(NSString *)identifier atIndex:(long long)index
{
    if (![identifier isKindOfClass:[NSString class]] ||
        identifier.length == 0 ||
        [_currentItemIdentifiers containsObject:identifier])
        return;
    if (index < 0) index = 0;
    if ((NSUInteger)index > _currentItems.count) index = (long long)_currentItems.count;
    if (!PearsToolbarDelegateAllows(self, identifier, index))
        return;
    // Delegate policy is arbitrary client code and may mutate the toolbar.
    // Re-check the insertion slot and identifier after that callout.
    if ([_currentItemIdentifiers containsObject:identifier])
        return;
    if (index < 0) index = 0;
    if ((NSUInteger)index > _currentItems.count)
        index = (long long)_currentItems.count;
    NSToolbarItem *item = PearsToolbarItemForIdentifier(self, identifier, YES);
    // A factory may return an item already owned by another toolbar. Do not
    // steal it: NSToolbarItem has one weak toolbar back-reference.
    if (![item.itemIdentifier isEqualToString:identifier] ||
        (item.toolbar != nil && item.toolbar != self))
        return;
    // The factory is another client callout and may have inserted this
    // identifier recursively while producing the item.
    if ([_currentItemIdentifiers containsObject:identifier])
        return;
    if (index < 0) index = 0;
    if ((NSUInteger)index > _currentItems.count)
        index = (long long)_currentItems.count;
    PearsToolbarNotifyDelegate(self, @selector(toolbarWillAddItem:),
                               NSToolbarWillAddItemNotification, item);
    // Notification observers can also mutate the collection. Avoid inserting
    // a duplicate or attaching an item that became owned elsewhere.
    if ([_currentItemIdentifiers containsObject:identifier] ||
        (item.toolbar != nil && item.toolbar != self))
        return;
    if (index < 0) index = 0;
    if ((NSUInteger)index > _currentItems.count)
        index = (long long)_currentItems.count;
    [item _setToolbar:self];
    [_currentItems insertObject:item atIndex:(NSUInteger)index];
    [_currentItemIdentifiers insertObject:[identifier copy] atIndex:(NSUInteger)index];
    [self pearsToolbarItemsDidChange];
    PearsToolbarSaveIfNeeded(self);
}
- (void)validateVisibleItems
{
    // Tahoe tracks validation in the toolbar flags. Besides preventing nested
    // validation, this keeps target callouts from recursively validating the
    // same items while they mutate toolbar state.
    if (_tbFlags.inAutovalidation)
        return;
    _tbFlags.inAutovalidation = 1;
    SEL validateToolbarItem = @selector(validateToolbarItem:);
    SEL validateUserInterfaceItem = @selector(validateUserInterfaceItem:);
    @try {
        // Validation callbacks are client code and may remove or hide items.
        // Iterate a stable list, then verify ownership and visibility again
        // before invoking the callback.
        NSMutableArray *itemsToValidate = [[NSMutableArray alloc]
            initWithArray:self.visibleItems];
        for (NSToolbarItem *item in self.pearsClippedItems)
            if (![itemsToValidate containsObject:item])
                [itemsToValidate addObject:item];
        for (NSToolbarItem *item in itemsToValidate) {
            BOOL remainsDisplayed = [self.visibleItems containsObject:item] ||
                [self.pearsClippedItems containsObject:item];
            if (!item.autovalidates || item.toolbar != self || !remainsDisplayed)
                continue;
            id target = item.target;
            if (target == nil)
                continue;
            SEL selector = [target respondsToSelector:validateToolbarItem] ?
                validateToolbarItem : validateUserInterfaceItem;
            if (![target respondsToSelector:selector])
                continue;
            id<PearsToolbarValidation> validator = target;
            BOOL enabled = selector == validateToolbarItem ?
                [validator validateToolbarItem:item] :
                [validator validateUserInterfaceItem:item];
            // The callback may have detached or hidden its item.
            if (item.toolbar == self &&
                ([self.visibleItems containsObject:item] ||
                 [self.pearsClippedItems containsObject:item]))
                item.enabled = enabled;
        }
    } @finally {
        _tbFlags.inAutovalidation = 0;
    }
}
- (void)removeItemAtIndex:(long long)index
{
    if (index < 0 || (NSUInteger)index >= _currentItems.count) return;
    NSToolbarItem *item = [_currentItems objectAtIndex:(NSUInteger)index];
    if ([_immovableItemIdentifiers containsObject:item.itemIdentifier])
        return;
    [item _setToolbar:nil];
    [_currentItems removeObjectAtIndex:(NSUInteger)index];
    [_currentItemIdentifiers removeObjectAtIndex:(NSUInteger)index];
    PearsToolbarNotifyDelegate(self, @selector(toolbarDidRemoveItem:),
                               NSToolbarDidRemoveItemNotification, item);
    if ([_selectedItemIdentifier isEqualToString:item.itemIdentifier])
        _selectedItemIdentifier = nil;
    else if (!PearsToolbarContainsVisibleSelectableIdentifier(
                 self, _selectedItemIdentifier))
        _selectedItemIdentifier = nil;
    [self pearsToolbarItemsDidChange];
    PearsToolbarSaveIfNeeded(self);
}
- (void)removeItemWithItemIdentifier:(NSString *)identifier
{
    NSUInteger index = [_currentItemIdentifiers indexOfObject:identifier];
    if (index != NSNotFound) [self removeItemAtIndex:(long long)index];
}
@end

@implementation NSToolbarItem
- (instancetype)initWithItemIdentifier:(NSString *)identifier
{
    self = [super init];
    if (self) {
        _itemIdentifier = [identifier copy];
        _label = [identifier copy];
        _paletteLabel = [identifier copy];
        _tbiFlags.isEnabled = 1;
    }
    return self;
}
- (NSString *)itemIdentifier { return _itemIdentifier; }
- (NSString *)title { return _title; }
- (void)setTitle:(NSString *)value
{
    _title = [value copy];
    [self pearsToolbarItemDidChange];
}
- (NSString *)label { return _label; }
- (void)setLabel:(NSString *)value
{
    _label = [value copy];
    [self pearsToolbarItemDidChange];
}
- (NSString *)paletteLabel { return _paletteLabel; }
- (void)setPaletteLabel:(NSString *)value { _paletteLabel = [value copy]; }
- (NSString *)toolTip { return _toolTip; }
- (void)setToolTip:(NSString *)value
{
    _toolTip = [value copy];
    [self pearsToolbarItemDidChange];
}
- (NSMenuItem *)menuFormRepresentation
{
    BOOL generated = [objc_getAssociatedObject(
        self, &PearsToolbarItemGeneratedMenuRepresentationKey) boolValue];
    if (_menuItemRep == nil) {
        NSString *title = self.label.length > 0 ? self.label :
            (self.title ?: self.itemIdentifier);
        _menuItemRep = [[NSMenuItem alloc] initWithTitle:title ?: @""
            action:self.action keyEquivalent:@""];
        generated = YES;
        objc_setAssociatedObject(self,
            &PearsToolbarItemGeneratedMenuRepresentationKey, @YES,
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (generated) {
        _menuItemRep.title = self.label.length > 0 ? self.label :
            (self.title ?: self.itemIdentifier);
        [_menuItemRep setAction:self.action];
        _menuItemRep.target = self.target;
        [_menuItemRep setEnabled:self.isEnabled];
        if ([_menuItemRep respondsToSelector:@selector(setImage:)])
            [(id)_menuItemRep setImage:self.image];
    }
    return _menuItemRep;
}
- (NSMenuItem *)_menuFormRepresentationForOverflowMenu
{
    return self.menuFormRepresentation;
}
- (void)setMenuFormRepresentation:(NSMenuItem *)representation
{
    _menuItemRep = representation;
    objc_setAssociatedObject(self,
        &PearsToolbarItemGeneratedMenuRepresentationKey, nil,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self pearsToolbarItemDidChange];
}
- (NSImage *)image { return _image; }
- (void)setImage:(NSImage *)value
{
    _image = value;
    [self pearsToolbarItemDidChange];
}
- (NSView *)view { return _view; }
- (void)setView:(NSView *)value
{
    _view = value;
    [self pearsToolbarItemDidChange];
}
- (long long)tag { return _tag; }
- (void)setTag:(long long)value { _tag = value; }
- (id)target
{
    @synchronized ([NSToolbarItem class]) {
        return [PearsToolbarTargets() objectForKey:self];
    }
}
- (void)setTarget:(id)value
{
    @synchronized ([NSToolbarItem class]) {
        NSMapTable *targets = PearsToolbarTargets();
        if (value == nil)
            [targets removeObjectForKey:self];
        else
            [targets setObject:value forKey:self];
    }
    [self pearsToolbarItemDidChange];
}
- (SEL)action
{
    return (SEL)[objc_getAssociatedObject(self, &PearsToolbarItemActionKey) pointerValue];
}
- (void)setAction:(SEL)value
{
    NSValue *boxed = value == NULL ? nil : [NSValue valueWithPointer:(const void *)value];
    objc_setAssociatedObject(self, &PearsToolbarItemActionKey, boxed,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self pearsToolbarItemDidChange];
}
- (signed char)isEnabled { return _tbiFlags.isEnabled; }
- (void)setEnabled:(signed char)value
{
    _tbiFlags.isEnabled = value != 0;
    [self pearsToolbarItemDidChange];
}
- (signed char)autovalidates
{
    NSNumber *value = objc_getAssociatedObject(self,
        &PearsToolbarItemAutovalidatesKey);
    return value == nil ? 1 : (signed char)value.boolValue;
}
- (void)setAutovalidates:(signed char)value
{
    objc_setAssociatedObject(self, &PearsToolbarItemAutovalidatesKey,
                             @(value != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)validate
{
    NSToolbar *toolbar = self.toolbar;
    if (!self.autovalidates || toolbar == nil ||
        (![toolbar.visibleItems containsObject:self] &&
         ![toolbar.pearsClippedItems containsObject:self]))
        return;
    id target = self.target;
    if (target == nil)
        return;
    SEL toolbarSelector = @selector(validateToolbarItem:);
    SEL interfaceSelector = @selector(validateUserInterfaceItem:);
    if ([target respondsToSelector:toolbarSelector])
        self.enabled = [(id<PearsToolbarValidation>)target
            validateToolbarItem:self];
    else if ([target respondsToSelector:interfaceSelector])
        self.enabled = [(id<PearsToolbarValidation>)target
            validateUserInterfaceItem:self];
}
- (signed char)validateMenuItem:(id)item
{
    (void)item;
    [self validate];
    return self.isEnabled;
}
- (NSToolbar *)toolbar { return _toolbar; }
- (void)_setToolbar:(NSToolbar *)toolbar { _toolbar = toolbar; }
- (void)pearsToolbarItemDidChange
{
    [self.toolbar pearsToolbarItemsDidChange];
}
- (NSToolbarItemGroup *)itemGroup { return _itemGroup; }
- (void)setItemGroup:(NSToolbarItemGroup *)group { _itemGroup = group; }
- (NSSize)minSize { return NSMakeSize(_minSize.width, _minSize.height); }
- (void)setMinSize:(NSSize)size
{
    _minSize.width = isfinite(size.width) ? fmax(0.0, size.width) : 0.0;
    _minSize.height = isfinite(size.height) ? fmax(0.0, size.height) : 0.0;
    [self pearsToolbarItemDidChange];
}
- (NSSize)maxSize { return NSMakeSize(_maxSize.width, _maxSize.height); }
- (void)setMaxSize:(NSSize)size
{
    _maxSize.width = isfinite(size.width) ? fmax(0.0, size.width) : 0.0;
    _maxSize.height = isfinite(size.height) ? fmax(0.0, size.height) : 0.0;
    [self pearsToolbarItemDidChange];
}
- (long long)visibilityPriority
{
    NSNumber *priority = objc_getAssociatedObject(self,
        &PearsToolbarItemVisibilityPriorityKey);
    return priority == nil ? 0 : priority.longLongValue;
}
- (void)setVisibilityPriority:(long long)priority
{
    if (self.visibilityPriority == priority)
        return;
    objc_setAssociatedObject(self, &PearsToolbarItemVisibilityPriorityKey, @(priority),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self pearsToolbarItemDidChange];
}
- (signed char)isHidden { return _tbiFlags.hidden; }
- (void)setHidden:(signed char)hidden
{
    if (_tbiFlags.hidden == (hidden != 0))
        return;
    _tbiFlags.hidden = hidden != 0;
    NSToolbar *toolbar = self.toolbar;
    if (toolbar != nil &&
        [toolbar.selectedItemIdentifier isEqualToString:self.itemIdentifier] &&
        !self.isVisible)
        toolbar.selectedItemIdentifier = nil;
    [self pearsToolbarItemDidChange];
}
- (signed char)isVisible
{
    if (_tbiFlags.hidden)
        return 0;
    NSToolbar *toolbar = self.toolbar;
    return toolbar == nil || [toolbar.visibleItems containsObject:self];
}
- (signed char)isSpace
{
    return [self.itemIdentifier isEqualToString:
                NSToolbarFlexibleSpaceItemIdentifier] ||
           [self.itemIdentifier isEqualToString:NSToolbarSpaceItemIdentifier];
}
- (signed char)isTrackingSeparator
{
    Class trackingSeparatorClass = NSClassFromString(
        @"NSTrackingSeparatorToolbarItem");
    return trackingSeparatorClass != Nil &&
        [self isKindOfClass:trackingSeparatorClass];
}
- (signed char)isCollapsed
{
    return self.toolbar != nil && !self.isHidden && !self.isVisible;
}
- (signed char)isGapItem
{
    // TODO: Model private gap-item subclasses after their construction path is known.
    return 0;
}
- (signed char)isGroupItem
{
    return [self isKindOfClass:[NSToolbarItemGroup class]];
}
- (signed char)_isPartitionItem
{
    // TODO: Report true for measured split-view partition items.
    return 0;
}
- (signed char)_isCustomItemType { return _tbiFlags.isCustomItemType; }
- (signed char)allowsDuplicatesInToolbar { return 0; }
- (unsigned long long)itemPosition
{
    NSToolbar *toolbar = self.toolbar;
    if (toolbar == nil)
        return _itemPosition;
    NSUInteger index = [toolbar.items indexOfObjectIdenticalTo:self];
    return index == NSNotFound ? _itemPosition : (unsigned long long)index;
}
@end

@implementation NSToolbarItemGroup {
    NSMutableArray *_groupItems;
    long long _controlRepresentation;
    long long _selectionMode;
    NSString *_title;
    NSImage *_image;
    id _target;
    SEL _action;
    unsigned long long _itemPosition;
    struct { unsigned int dirtiedLayout:1; } _giFlags;
}
- (NSMenuItem *)_menuFormRepresentationForOverflowMenu
{
    NSString *title = self.label.length > 0 ? self.label :
        (self.title.length > 0 ? self.title : self.itemIdentifier);
    NSMenuItem *representation = [[NSMenuItem alloc] initWithTitle:title ?: @""
        action:NULL keyEquivalent:@""];
    NSMenu *submenu = [[NSMenu alloc] initWithTitle:title ?: @""];
    for (NSToolbarItem *subitem in _groupItems) {
        NSMenuItem *entry = [subitem _menuFormRepresentationForOverflowMenu];
        if (entry != nil)
            [submenu addItem:entry];
    }
    representation.submenu = submenu.numberOfItems > 0 ? submenu : nil;
    [representation setEnabled:self.isEnabled];
    return representation;
}
- (void)_performToolbarGroupAction:(id)sender
{
    if (_groupItems.count == 0 || !self.isEnabled)
        return;
    long long index = [sender respondsToSelector:@selector(tag)] ?
        (long long)[sender tag] : self.selectedIndex;
    if (index < 0 || (NSUInteger)index >= _groupItems.count)
        index = self.selectedIndex >= 0 &&
            (NSUInteger)self.selectedIndex < _groupItems.count ?
                self.selectedIndex : 0;
    if (_selectionMode != 2 || self.selectedIndex != index)
        self.selectedIndex = index;
    NSToolbarItem *subitem = _groupItems[(NSUInteger)index];
    id actionTarget = subitem.target ?: _target;
    SEL action = subitem.action != NULL ? subitem.action : _action;
    if (actionTarget != nil && action != NULL &&
        [actionTarget respondsToSelector:action])
        ((void (*)(id, SEL, id))objc_msgSend)(actionTarget, action, sender);
}
- (NSArray *)subitems { return [_groupItems copy] ?: @[]; }
- (void)setSubitems:(NSArray *)items
{
    NSArray *validatedItems = [items isKindOfClass:[NSArray class]] ? items : @[];
    for (NSToolbarItem *item in _groupItems)
        if (item.itemGroup == self)
            item.itemGroup = nil;
    _groupItems = [[NSMutableArray alloc] init];
    for (id value in validatedItems) {
        if (![value isKindOfClass:[NSToolbarItem class]] ||
            [value isKindOfClass:[NSToolbarItemGroup class]] || value == self)
            continue;
        NSToolbarItem *item = value;
        if (item.itemGroup != nil && item.itemGroup != self)
            continue;
        [_groupItems addObject:item];
        item.itemGroup = self;
    }
    if (self.selectedIndex >= (long long)_groupItems.count)
        self.selectedIndex = -1;
    [self pearsToolbarItemDidChange];
}
- (long long)controlRepresentation { return _controlRepresentation; }
- (void)setControlRepresentation:(long long)value
{
    if (value < 0 || value > 2)
        return;
    _controlRepresentation = value;
    [self pearsToolbarItemDidChange];
}
- (long long)selectionMode { return _selectionMode; }
- (void)setSelectionMode:(long long)value
{
    if (value < 0 || value > 2)
        return;
    _selectionMode = value;
    [self pearsToolbarItemDidChange];
}
- (long long)selectedIndex
{
    id value = objc_getAssociatedObject(self, &PearsToolbarGroupSelectedIndexKey);
    return value == nil ? -1 : [value longLongValue];
}
- (void)setSelectedIndex:(long long)value
{
    long long count = (long long)_groupItems.count;
    if (value < 0 || value >= count)
        value = -1;
    objc_setAssociatedObject(self, &PearsToolbarGroupSelectedIndexKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self pearsToolbarItemDidChange];
}
- (NSString *)title { return _title; }
- (void)setTitle:(NSString *)value
{
    _title = [value copy];
    [self pearsToolbarItemDidChange];
}
- (NSImage *)image { return _image; }
- (void)setImage:(NSImage *)value
{
    _image = value;
    [self pearsToolbarItemDidChange];
}
- (id)target { return _target; }
- (void)setTarget:(id)value
{
    _target = value;
    [self pearsToolbarItemDidChange];
}
- (SEL)action { return _action; }
- (void)setAction:(SEL)value
{
    _action = value;
    [self pearsToolbarItemDidChange];
}
@end
