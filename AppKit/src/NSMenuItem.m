// SPDX-License-Identifier: MIT
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSAttributedString.h>
#import <objc/runtime.h>

static char PearsMenuItemRepresentedObjectKey;
static char PearsMenuItemPresentationStateKey;
static char PearsMenuItemAllowsHiddenKeyEquivalentKey;
static char PearsMenuItemAttributedTitleKey;

@interface PearsMenuItemPresentationState : NSObject
@property (nonatomic) NSInteger indentationLevel;
@property (nonatomic) NSInteger state;
@end
@implementation PearsMenuItemPresentationState
@end

static PearsMenuItemPresentationState *presentation_state(NSMenuItem *item,
                                                           BOOL create)
{
    PearsMenuItemPresentationState *state = objc_getAssociatedObject(
        item, &PearsMenuItemPresentationStateKey);
    if (state == nil && create) {
        state = [[PearsMenuItemPresentationState alloc] init];
        objc_setAssociatedObject(item, &PearsMenuItemPresentationStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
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
- (void)setTitle:(NSString *)title { _title = [title copy] ?: @""; }
- (NSAttributedString *)attributedTitle
{
    return objc_getAssociatedObject(self, &PearsMenuItemAttributedTitleKey);
}

- (void)setAttributedTitle:(NSAttributedString *)title
{
    objc_setAssociatedObject(self, &PearsMenuItemAttributedTitleKey, [title copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (NSString *)keyEquivalent { return _keyEquivalent; }
- (void)setKeyEquivalent:(NSString *)keyEquivalent
{
    _keyEquivalent = [keyEquivalent copy] ?: @"";
}
- (unsigned long long)keyEquivalentModifierMask
{
    return (unsigned long long)_keyEquivalentModifierMask << 16;
}
- (void)setKeyEquivalentModifierMask:(unsigned long long)mask
{
    _keyEquivalentModifierMask = (unsigned char)((mask >> 16) & 0xff);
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
}
- (SEL)action { return _action; }
- (void)setAction:(SEL)action { _action = action; }
- (NSInteger)tag { return _tag; }
- (void)setTag:(NSInteger)tag { _tag = tag; }
- (NSMenu *)menu { return _menu; }
- (void)setMenu:(NSMenu *)menu
{
    if (_menu == menu)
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
    if (_submenu.supermenu == _menu)
        _submenu.supermenu = nil;
    _submenu = submenu;
    if (_menu != nil && _submenu != nil)
        _submenu.supermenu = _menu;
}
- (BOOL)hasSubmenu { return _submenu != nil; }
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
}

- (BOOL)isHidden { return _miFlags.hidden; }
- (void)setHidden:(BOOL)hidden { _miFlags.hidden = hidden; }
- (BOOL)isAlternate { return _miFlags.alternate; }
- (void)setAlternate:(BOOL)alternate { _miFlags.alternate = alternate; }
- (NSInteger)indentationLevel
{
    return presentation_state(self, YES).indentationLevel;
}
- (void)setIndentationLevel:(NSInteger)level
{
    presentation_state(self, YES).indentationLevel = level < 0 ? 0 : level;
}
- (NSInteger)state { return presentation_state(self, YES).state; }
- (void)setState:(NSInteger)state
{
    presentation_state(self, YES).state = state < -1 ? -1 : state > 1 ? 1 : state;
}
- (BOOL)isHiddenInRepresentation { return _miFlags.isHiddenInRepresentation; }
- (void)setHiddenInRepresentation:(BOOL)hidden
{
    _miFlags.isHiddenInRepresentation = hidden;
}
- (BOOL)isSeparatorItem { return _miFlags.isSeparator; }

@end
