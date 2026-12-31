// SPDX-License-Identifier: MIT
#import <AppKit/NSMenuToolbarItem.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSView.h>
#import <AppKit/NSFont.h>
#import <objc/message.h>

@interface NSToolbarItem (PearsMenuToolbarSynchronization)
- (void)pearsToolbarItemDidChange;
@end

@interface NSMenuToolbarItem (PearsMenuToolbarDisplayConfiguration)
- (void)_configureControlRepresentation;
- (void)_setControlSizeAndFontForDisplayMode:(unsigned long long)mode
                                   sizeMode:(unsigned long long)sizeMode;
@end

@implementation NSMenuToolbarItem
- (id)initWithItemIdentifier:(NSString *)identifier
{
    self = [super initWithItemIdentifier:identifier];
    if (self) _showsIndicator = 1;
    return self;
}
- (NSMenu *)menu { return _menu; }
- (void)setMenu:(NSMenu *)menu
{
    if (_menu == menu)
        return;
    _menu = menu;
    if (_control != nil && [_control respondsToSelector:@selector(setMenu:)])
        [(id)_control setMenu:menu];
    [self pearsToolbarItemDidChange];
}
- (signed char)showsIndicator { return _showsIndicator; }
- (void)setShowsIndicator:(signed char)value
{
    // Tahoe preserves the caller's signed-char value and only notifies the
    // control when that byte actually changes.
    if (_showsIndicator == value)
        return;

    _showsIndicator = value;
    if ([_control respondsToSelector:@selector(setShowsIndicator:)])
        [(id)_control setShowsIndicator:value];
    [self pearsToolbarItemDidChange];
}
- (id)target { return _target; }
- (void)setTarget:(id)value
{
    _target = value;
    if ([_control respondsToSelector:@selector(setTarget:)])
        [(id)_control setTarget:self];
    [self pearsToolbarItemDidChange];
}
- (SEL)action { return _action; }
- (void)setAction:(SEL)value
{
    _action = value;
    if ([_control respondsToSelector:@selector(setAction:)])
        [(id)_control setAction:@selector(_performAction:)];
    [self pearsToolbarItemDidChange];
}
- (NSImage *)image { return _menuItemImage; }
- (void)setImage:(NSImage *)image
{
    _menuItemImage = image;
    if ([_control respondsToSelector:@selector(setImage:)])
        [(id)_control setImage:image];
    [self pearsToolbarItemDidChange];
}
- (NSString *)title { return _menuItemTitle; }
- (void)setTitle:(NSString *)title
{
    _menuItemTitle = [title copy];
    if ([_control respondsToSelector:@selector(setTitle:)])
        [(id)_control setTitle:_menuItemTitle ?: @""];
    [self pearsToolbarItemDidChange];
}
- (NSView *)view
{
    [self _configureControlRepresentation];
    return _control;
}
- (id)menuFormRepresentation
{
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:(_menuItemTitle ?: @"")
                                                  action:_action
                                           keyEquivalent:@""];
    item.target = _target;
    item.menu = _menu;
    if ([item respondsToSelector:@selector(setImage:)])
        [(id)item setImage:_menuItemImage];
    return item;
}
- (id)_imageToDisplay { return _menuItemImage; }
- (signed char)_isCustomItemType { return 1; }
- (signed char)_validatesWithoutPrimaryAction { return 1; }
- (void)validate { }
- (void)configureForDisplayMode:(unsigned long long)mode andSizeMode:(unsigned long long)sizeMode
{
    [self _configureControlRepresentation];
    BOOL showsLabel = mode == 2 || mode == 3;
    BOOL showsImage = mode == 1 || mode == 2;
    if ([_control respondsToSelector:@selector(setTitle:)])
        [(id)_control setTitle:showsLabel ? (_menuItemTitle ?: @"") : @""];
    if ([_control respondsToSelector:@selector(setImage:)])
        [(id)_control setImage:showsImage ? _menuItemImage : nil];
    [self _setControlSizeAndFontForDisplayMode:mode sizeMode:sizeMode];
}
- (void)_configureControlRepresentation
{
    if (_control == nil) {
        Class controlClass = NSClassFromString(_action ? @"NSButton" : @"NSPopUpButton");
        if (controlClass == Nil)
            return;
        _control = [[controlClass alloc] init];
    }

    if ([_control respondsToSelector:@selector(setTitle:)])
        [(id)_control setTitle:_menuItemTitle ?: @""];
    if ([_control respondsToSelector:@selector(setMenu:)])
        [(id)_control setMenu:_menu];
    if ([_control respondsToSelector:@selector(setShowsIndicator:)])
        [(id)_control setShowsIndicator:_showsIndicator];
    if ([_control respondsToSelector:@selector(setTarget:)])
        [(id)_control setTarget:self];
    if ([_control respondsToSelector:@selector(setAction:)])
        [(id)_control setAction:@selector(_performAction:)];
    if ([_control respondsToSelector:@selector(setImage:)])
        [(id)_control setImage:_menuItemImage];
    if ([_control respondsToSelector:@selector(setEnabled:)])
        [(id)_control setEnabled:self.isEnabled];
}
- (void)setEnabled:(signed char)value
{
    [super setEnabled:value];
    if ([_control respondsToSelector:@selector(setEnabled:)])
        [(id)_control setEnabled:value != 0];
}
- (void)_setControlSizeAndFontForDisplayMode:(unsigned long long)mode sizeMode:(unsigned long long)sizeMode
{
    (void)mode;
    NSUInteger controlSize = sizeMode > 2 ? 1 : (NSUInteger)sizeMode;
    if ([_control respondsToSelector:@selector(setControlSize:)])
        ((void (*)(id, SEL, NSUInteger))objc_msgSend)(_control,
            @selector(setControlSize:), controlSize);
    if ([_control respondsToSelector:@selector(setFont:)]) {
        CGFloat pointSize = sizeMode == 2 ? 15.0 :
            (sizeMode == 0 ? 11.0 : 13.0);
        ((void (*)(id, SEL, id))objc_msgSend)(_control,
            @selector(setFont:), [NSFont systemFontOfSize:pointSize]);
    }
}
- (void)_performAction:(id)sender
{
    if (_target && _action && [_target respondsToSelector:_action])
        ((void (*)(id, SEL, id))objc_msgSend)(_target, _action, sender);
}
@end
