// SPDX-License-Identifier: MIT
#import <AppKit/NSMenuToolbarItem.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSView.h>
#import <objc/message.h>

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
}
- (signed char)showsIndicator { return _showsIndicator; }
- (void)setShowsIndicator:(signed char)value { _showsIndicator = value != 0; }
- (id)target { return _target; }
- (void)setTarget:(id)value { _target = value; }
- (SEL)action { return _action; }
- (void)setAction:(SEL)value { _action = value; }
- (NSImage *)image { return _menuItemImage; }
- (void)setImage:(NSImage *)image { _menuItemImage = image; }
- (NSString *)title { return _menuItemTitle; }
- (void)setTitle:(NSString *)title { _menuItemTitle = [title copy]; }
- (id)menuFormRepresentation { return _menu; }
- (id)_imageToDisplay { return _menuItemImage; }
- (signed char)_isCustomItemType { return 1; }
- (signed char)_validatesWithoutPrimaryAction { return 1; }
- (void)validate { }
- (void)configureForDisplayMode:(unsigned long long)mode andSizeMode:(unsigned long long)sizeMode
{
    (void)mode;
    (void)sizeMode;
}
- (void)_configureControlRepresentation { }
- (void)_setControlSizeAndFontForDisplayMode:(unsigned long long)mode sizeMode:(unsigned long long)sizeMode
{
    (void)mode;
    (void)sizeMode;
}
- (void)_performAction:(id)sender
{
    if (_target && _action && [_target respondsToSelector:_action])
        ((void (*)(id, SEL, id))objc_msgSend)(_target, _action, sender);
}
@end
