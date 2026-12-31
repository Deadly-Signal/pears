// SPDX-License-Identifier: MIT
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSAttributedString.h>
#import <objc/runtime.h>

@interface NSMenu (PearsMenuItemInvalidation)
- (void)itemChanged:(NSMenuItem *)item;
@end

static char PearsMenuItemRepresentedObjectKey;
static char PearsMenuItemAllowsHiddenKeyEquivalentKey;
static char PearsMenuItemAttributedTitleKey;
static char PearsMenuItemSubtitleKey;
static char PearsMenuItemViewKey;
static char PearsMenuItemImageKey;
static char PearsMenuItemOnStateImageKey;
static char PearsMenuItemOffStateImageKey;
static char PearsMenuItemMixedStateImageKey;
static char PearsMenuItemToolTipKey;

static BOOL pears_menu_would_create_submenu_cycle(NSMenu *owningMenu,
                                                   NSMenu *submenu)
{
    if (owningMenu == nil || submenu == nil)
        return NO;

    // Reject ancestor relationships and already-cyclic supermenu chains.
    NSMenu *fastAncestor = owningMenu;
    for (NSMenu *ancestor = owningMenu; ancestor != nil;
         ancestor = ancestor.supermenu) {
        if (ancestor == submenu)
            return YES;
        fastAncestor = fastAncestor.supermenu.supermenu;
        if (fastAncestor != nil && fastAncestor == ancestor.supermenu)
            return YES;
    }
    return NO;
}

@implementation NSMenuItem

+ (instancetype)separatorItem
{
    NSMenuItem *item = [[self alloc] initWithTitle:@"" action:NULL
                                     keyEquivalent:@""];
    item->_miFlags.isSeparator = 1;
    [item setEnabled:NO];
    return item;
}

- (instancetype)initWithTitle:(NSString *)title
                        action:(SEL)action
                 keyEquivalent:(NSString *)keyEquivalent
{
    self = [super init];
    if (self != nil) {
        _title = [title copy] ?: @"";
        _keyEquivalent = [keyEquivalent copy] ?: @"";
        _action = action;
        // Tahoe stores the public command modifier as bit 0x10 in this byte.
        _keyEquivalentModifierMask = 0x10;
        _miFlags.disabled = 0;
    }
    return self;
}

- (NSString *)title { return _title; }
- (void)setTitle:(NSString *)title
{
    _title = [title copy] ?: @"";
    if (_menu != nil)
        [_menu itemChanged:self];
}
- (NSAttributedString *)attributedTitle
{
    return objc_getAssociatedObject(self, &PearsMenuItemAttributedTitleKey);
}

- (void)setAttributedTitle:(NSAttributedString *)title
{
    objc_setAssociatedObject(self, &PearsMenuItemAttributedTitleKey, [title copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (_menu != nil)
        [_menu itemChanged:self];
}

- (NSString *)subtitle
{
    return objc_getAssociatedObject(self, &PearsMenuItemSubtitleKey);
}

- (void)setSubtitle:(NSString *)subtitle
{
    objc_setAssociatedObject(self, &PearsMenuItemSubtitleKey, [subtitle copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (_menu != nil)
        [_menu itemChanged:self];
}

- (NSString *)keyEquivalent { return _keyEquivalent; }
- (void)setKeyEquivalent:(NSString *)keyEquivalent
{
    _keyEquivalent = [keyEquivalent copy] ?: @"";
    if (_menu != nil)
        [_menu itemChanged:self];
}
- (unsigned long long)keyEquivalentModifierMask
{
    return (unsigned long long)_keyEquivalentModifierMask << 16;
}
- (void)setKeyEquivalentModifierMask:(unsigned long long)mask
{
    _keyEquivalentModifierMask = (unsigned char)((mask >> 16) & 0xff);
    if (_menu != nil)
        [_menu itemChanged:self];
}
- (signed char)allowsKeyEquivalentWhenHidden
{
    NSNumber *allowed = objc_getAssociatedObject(
        self, &PearsMenuItemAllowsHiddenKeyEquivalentKey);
    return allowed == nil ? 0 : (signed char)allowed.boolValue;
}
- (void)setAllowsKeyEquivalentWhenHidden:(signed char)allowed
{
    objc_setAssociatedObject(self, &PearsMenuItemAllowsHiddenKeyEquivalentKey,
                             @(allowed != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (_menu != nil)
        [_menu itemChanged:self];
}
- (SEL)action { return _action; }
- (void)setAction:(SEL)action
{
    _action = action;
    if (_menu != nil)
        [_menu itemChanged:self];
}
- (NSInteger)tag { return _tag; }
- (void)setTag:(NSInteger)tag { _tag = tag; }
- (NSMenu *)menu { return _menu; }
- (NSMenuItem *)parentItem
{
    NSMenu *parentMenu = _menu.supermenu;
    if (parentMenu == nil)
        return nil;

    for (NSInteger index = 0; index < parentMenu.numberOfItems; index++) {
        NSMenuItem *candidate = [parentMenu itemAtIndex:index];
        if (candidate.submenu == _menu)
            return candidate;
    }
    return nil;
}
- (BOOL)pearsCanJoinMenu:(NSMenu *)menu
{
    return !pears_menu_would_create_submenu_cycle(menu, _submenu);
}
- (void)setMenu:(NSMenu *)menu
{
    if (_menu == menu)
        return;
    if (![self pearsCanJoinMenu:menu])
        return;
    if (_submenu.supermenu == _menu)
        _submenu.supermenu = nil;
    _menu = menu;
    if (_menu != nil && _submenu != nil)
        _submenu.supermenu = _menu;
}
- (NSMenu *)submenu { return _submenu; }
- (void)setSubmenu:(NSMenu *)submenu
{
    if (_submenu == submenu)
        return;
    if (pears_menu_would_create_submenu_cycle(_menu, submenu))
        return;
    if (_submenu.supermenu == _menu)
        _submenu.supermenu = nil;
    _submenu = submenu;
    if (_menu != nil && _submenu != nil)
        _submenu.supermenu = _menu;
    if (_menu != nil)
        [_menu itemChanged:self];
}
- (BOOL)hasSubmenu { return _submenu != nil; }
- (NSView *)view
{
    return objc_getAssociatedObject(self, &PearsMenuItemViewKey);
}

- (void)setView:(NSView *)view
{
    NSView *oldView = objc_getAssociatedObject(self, &PearsMenuItemViewKey);
    if (oldView == view)
        return;
    objc_setAssociatedObject(self, &PearsMenuItemViewKey, view,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (_menu != nil)
        [_menu itemChanged:self];
}

- (id)target { return _target; }
- (void)setTarget:(id)target { _target = target; }

- (id)representedObject
{
    return objc_getAssociatedObject(self, &PearsMenuItemRepresentedObjectKey);
}

- (void)setRepresentedObject:(id)object
{
    objc_setAssociatedObject(self, &PearsMenuItemRepresentedObjectKey, object,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (BOOL)isEnabled
{
    return !_miFlags.disabled;
}

- (void)setEnabled:(BOOL)enabled
{
    _miFlags.disabled = !enabled;
    if (_menu != nil)
        [_menu itemChanged:self];
}

- (BOOL)isHidden { return _miFlags.hidden; }
- (void)setHidden:(BOOL)hidden
{
    _miFlags.hidden = hidden;
    if (_menu != nil)
        [_menu itemChanged:self];
}
- (BOOL)isHiddenOrHasHiddenAncestor
{
    if (_miFlags.hidden)
        return YES;

    NSMenu *owningMenu = _menu;
    if (owningMenu == nil)
        return NO;

    // A submenu's supermenu identifies the menu that owns its parent item.
    NSMenu *parentMenu = owningMenu.supermenu;
    if (parentMenu == nil)
        return NO;

    for (NSInteger index = 0; index < parentMenu.numberOfItems; index++) {
        NSMenuItem *parentItem = [parentMenu itemAtIndex:index];
        if (parentItem.submenu == owningMenu)
            return parentItem.hiddenOrHasHiddenAncestor;
    }
    return NO;
}
- (BOOL)isAlternate { return _miFlags.alternate; }
- (void)setAlternate:(BOOL)alternate
{
    _miFlags.alternate = alternate;
    if (_menu != nil)
        [_menu itemChanged:self];
}
- (NSImage *)image
{
    return objc_getAssociatedObject(self, &PearsMenuItemImageKey);
}

- (void)setImage:(NSImage *)image
{
    objc_setAssociatedObject(self, &PearsMenuItemImageKey, image,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (_menu != nil)
        [_menu itemChanged:self];
}

- (NSImage *)onStateImage
{
    return objc_getAssociatedObject(self, &PearsMenuItemOnStateImageKey);
}

- (void)setOnStateImage:(NSImage *)image
{
    objc_setAssociatedObject(self, &PearsMenuItemOnStateImageKey, image,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (_menu != nil)
        [_menu itemChanged:self];
}

- (NSImage *)offStateImage
{
    return objc_getAssociatedObject(self, &PearsMenuItemOffStateImageKey);
}

- (void)setOffStateImage:(NSImage *)image
{
    objc_setAssociatedObject(self, &PearsMenuItemOffStateImageKey, image,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (_menu != nil)
        [_menu itemChanged:self];
}

- (NSImage *)mixedStateImage
{
    return objc_getAssociatedObject(self, &PearsMenuItemMixedStateImageKey);
}

- (void)setMixedStateImage:(NSImage *)image
{
    objc_setAssociatedObject(self, &PearsMenuItemMixedStateImageKey, image,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (_menu != nil)
        [_menu itemChanged:self];
}

- (NSString *)toolTip
{
    return objc_getAssociatedObject(self, &PearsMenuItemToolTipKey);
}

- (void)setToolTip:(NSString *)toolTip
{
    objc_setAssociatedObject(self, &PearsMenuItemToolTipKey, [toolTip copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (_menu != nil)
        [_menu itemChanged:self];
}

- (NSInteger)indentationLevel
{
    return (NSInteger)_miFlags.indent;
}
- (void)setIndentationLevel:(NSInteger)level
{
    /* Tahoe's __miFlags.indent is an unsigned four-bit field. */
    _miFlags.indent = (unsigned int)(level < 0 ? 0 : level > 15 ? 15 : level);
    if (_menu != nil)
        [_menu itemChanged:self];
}
- (NSInteger)state
{
    // Tahoe's two-bit encoding uses 3 for the public mixed state (-1).
    return _miFlags.state == 3 ? -1 : (NSInteger)_miFlags.state;
}
- (void)setState:(NSInteger)state
{
    /* The two-bit signed state encoding is off=0, on=1, mixed=3 (-1). */
    NSInteger normalized = state < -1 ? -1 : state > 1 ? 1 : state;
    _miFlags.state = (unsigned int)(normalized < 0 ? 3 : normalized);
    if (_menu != nil)
        [_menu itemChanged:self];
}
- (BOOL)isHiddenInRepresentation { return _miFlags.isHiddenInRepresentation; }
- (void)setHiddenInRepresentation:(BOOL)hidden
{
    _miFlags.isHiddenInRepresentation = hidden;
}
- (BOOL)isSeparatorItem { return _miFlags.isSeparator; }

- (id)copyWithZone:(NSZone *)zone
{
    NSMenuItem *copy = [[[self class] allocWithZone:zone]
        initWithTitle:self.title action:self.action
        keyEquivalent:self.keyEquivalent];
    // `separatorItem` is encoded in the measured flags rather than exposed by
    // an initializer, so preserve it explicitly when copying the item.
    copy->_miFlags.isSeparator = _miFlags.isSeparator;
    copy.target = self.target;
    copy.tag = self.tag;
    copy.keyEquivalentModifierMask = self.keyEquivalentModifierMask;
    copy.allowsKeyEquivalentWhenHidden = self.allowsKeyEquivalentWhenHidden;
    copy.enabled = self.enabled;
    copy.hidden = self.hidden;
    copy.alternate = self.alternate;
    copy.image = self.image;
    copy.onStateImage = self.onStateImage;
    copy.offStateImage = self.offStateImage;
    copy.mixedStateImage = self.mixedStateImage;
    copy.toolTip = self.toolTip;
    copy.indentationLevel = self.indentationLevel;
    copy.state = self.state;
    copy.attributedTitle = self.attributedTitle;
    copy.subtitle = self.subtitle;
    copy.representedObject = self.representedObject;
    copy.submenu = self.submenu;
    copy.view = self.view;
    return copy;
}

@end
