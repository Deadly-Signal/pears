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
@end
