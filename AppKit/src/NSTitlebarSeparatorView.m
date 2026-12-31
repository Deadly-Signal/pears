// SPDX-License-Identifier: MIT
#import <AppKit/NSTitlebarSeparatorView.h>
#import <AppKit/NSColor.h>

@implementation NSTitlebarSeparatorView
- (NSInteger)type { return _type; }
- (void)setType:(NSInteger)value
{
    if (_type != value) {
        _type = value;
        [self setNeedsDisplay:YES];
    }
}
- (BOOL)allowsVibrancy { return YES; }
- (BOOL)ignoreHitTest { return YES; }
- (NSSize)intrinsicContentSize { return NSMakeSize(-1.0, 1.0); }
- (void)drawRect:(NSRect)rect
{
    (void)rect;
    [[NSColor colorNamed:@"separatorColor"] set];
    NSRectFill(NSMakeRect(0.0, 0.0, self.bounds.size.width, 1.0));
}
- (void)updateLayer { [self setNeedsDisplay:YES]; }
@end
