// SPDX-License-Identifier: MIT

#import <AppKit/NSMenuItemViewer.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSColor.h>

@implementation NSMenuItemViewer
- (instancetype)initWithFrame:(NSRect)frame forMenuItem:(NSMenuItem *)item {
    self = [super initWithFrame:frame];
    if (self != nil) {
        _menuItem = item;
        _menuItemView = item.view;
        _minimumViewSize = _menuItemView.frame.size;
        if (_menuItemView != nil) [_menuItemView setFrame:self.bounds];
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
    if (_menuItem.enabled && index != NSNotFound)
        [menu performActionForItemAtIndex:index];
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
// TODO: Implement menu-tracking mouse dispatch and first-responder restoration.
@end
