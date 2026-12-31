// SPDX-License-Identifier: MIT

#import <AppKit/NSMenuItemViewer.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSColor.h>

@implementation NSMenuItemViewer
- (instancetype)initWithFrame:(NSRect)frame forMenuItem:(NSMenuItem *)item {
    self = [super initWithFrame:frame];
    if (self != nil) {
        _menuItem = item;
        _menuItemView = item.view;
        _minimumViewSize = _menuItemView.frame.size;
        if (_menuItemView != nil) {
            [_menuItemView setFrame:self.bounds];
            [self addSubview:_menuItemView];
        }
    }
    return self;
}
- (NSMenuItem *)menuItem { return _menuItem; }
- (NSView *)_menuItemView { return _menuItemView; }
- (void)_setMenuItemView:(NSView *)view {
    if (_menuItemView == view) return;
    [_menuItemView removeFromSuperview];
    _menuItemView = view;
    if (view != nil) {
        _minimumViewSize = view.frame.size;
        [view setFrame:self.bounds];
        [self addSubview:view];
    }
    [self setNeedsDisplay:YES];
}
- (signed char)isHighlighted { return _highlighted; }
- (void)setHighlighted:(signed char)value {
    _highlighted = value != 0;
    [self setNeedsDisplay:YES];
}
- (void)update {
    if (_menuItemView != _menuItem.view) [self _setMenuItemView:_menuItem.view];
    [self setNeedsDisplay:YES];
}
- (void)mouseEntered:(id)event {
    (void)event;
    self.highlighted = _menuItem.enabled && !_menuItem.separatorItem;
}
- (void)mouseExited:(id)event {
    (void)event;
    self.highlighted = NO;
}
- (void)mouseDown:(id)event {
    (void)event;
    NSMenu *menu = _menuItem.menu;
    NSInteger index = [menu indexOfItem:_menuItem];
    if (menu == nil || index < 0 || [menu itemAtIndex:index] != _menuItem ||
        !_menuItem.enabled || _menuItem.hidden || _menuItem.separatorItem)
        return;
    if (_menuItem.hasSubmenu) {
        NSWindow *window = self.window;
        if (window == nil)
            return;
        NSPoint anchor = NSMakePoint(NSMaxX(self.bounds), NSMidY(self.bounds));
        NSPoint screenPoint = [window convertPointToScreen:
            [self convertPoint:anchor toView:nil]];
        [_menuItem.submenu popUpMenuPositioningItem:nil
            atLocation:screenPoint inView:nil];
    } else {
        [menu performActionForItemAtIndex:index];
    }
}
- (void)setFrameSize:(NSSize)size {
    [super setFrameSize:size];
    [_menuItemView setFrame:self.bounds];
}
- (void)drawRect:(NSRect)dirtyRect {
    (void)dirtyRect;
    if (_highlighted) {
        [[NSColor selectedControlColor] set];
        NSRectFill(self.bounds);
    }
}
@end
