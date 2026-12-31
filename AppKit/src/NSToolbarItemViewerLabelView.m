// SPDX-License-Identifier: MIT
#import <AppKit/NSToolbarItemViewerLabelView.h>

@implementation _NSToolbarItemViewerLabelView
- (instancetype)initWithFrame:(NSRect)frame text:(NSString *)text {
    self = [super initWithFrame:frame];
    if (self) self.stringValue = text ?: @"";
    return self;
}
- (NSToolbarItem *)item { return _item; }
- (void)setItem:(NSToolbarItem *)item { _item = item; }
- (long long)state { return _state; }
- (void)setState:(long long)value { _state = value; [self setNeedsDisplay:YES]; }
- (signed char)showingRollover { return _showingRollover; }
- (void)setShowingRollover:(signed char)value { _showingRollover = value; [self setNeedsDisplay:YES]; }
- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    // NSControl's normal cell path owns text layout; keep the state/rollover
    // surface safe even when a caller has not installed a cell yet.
    if ([self cell] != nil)
        [super drawRect:dirtyRect];
}
@end
