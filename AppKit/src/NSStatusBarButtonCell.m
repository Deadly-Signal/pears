// SPDX-License-Identifier: MIT
#import <AppKit/NSStatusBarButtonCell.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSStatusBar.h>

@implementation NSStatusBarButtonCell

// TODO: add menu tracking and primary/double/right-click dispatch parity.
- (instancetype)init
{
    self = [super initTextCell:@""];
    if (self != nil) {
        _selectionInset = (NSEdgeInsets){0.0, 0.0, 0.0, 0.0};
        _appOverrodeHighlightsBy = -1;
    }
    return self;
}
- (NSStatusBar *)statusBar
{
    return _fStatusBar;
}
- (void)setStatusBar:(NSStatusBar *)bar
{
    _fStatusBar = bar;
}
- (NSMenu *)statusMenu
{
    return _fStatusMenu;
}
- (void)setStatusMenu:(NSMenu *)menu
{
    _fStatusMenu = menu;
}
- (signed char)looksDisabled { return _looksDisabled; }
- (void)setLooksDisabled:(signed char)value
{
    _looksDisabled = value != 0;
}
- (NSEdgeInsets)selectionInset
{
    return _selectionInset;
}
- (void)setSelectionInset:(NSEdgeInsets)value
{
    _selectionInset = value;
}
- (SEL)doubleAction
{
    return _fDoubleAction;
}
- (void)setDoubleAction:(SEL)value
{
    _fDoubleAction = value;
}
- (void)drawWithFrame:(NSRect)frame inView:(id)view
{
    NSEdgeInsets inset = self.selectionInset;
    NSRect content = NSMakeRect(frame.origin.x + inset.left,
                                frame.origin.y + inset.bottom,
                                MAX(0.0, frame.size.width - inset.left - inset.right),
                                MAX(0.0, frame.size.height - inset.top - inset.bottom));
    [super drawWithFrame:content inView:view];
}

@end
