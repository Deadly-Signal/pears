// SPDX-License-Identifier: MIT
#import <AppKit/NSDrawerFrame.h>
#import <AppKit/NSColor.h>

@implementation NSDrawerFrame
- (instancetype)initWithFrame:(NSRect)frame styleMask:(unsigned long long)mask owner:(id)owner
{
    (void)mask;
    (void)owner;
    return [super initWithFrame:frame];
}
- (BOOL)isOpaque { return NO; }
- (NSRect)contentRect { return self.bounds; }
- (void)setEdge:(unsigned long long)edge { drawerEdge = edge; [self setNeedsDisplay:YES]; }
- (void)drawRect:(NSRect)rect
{
    // TODO: Add measured edge-specific chrome and resize tracking when drawer
    // edge metrics and the tracking contract are available; retain plain fill.
    (void)rect;
    [[NSColor windowBackgroundColor] set];
    NSRectFill(self.bounds);
}
- (void)drawerDidOpen:(id)sender { (void)sender; [self setNeedsDisplay:YES]; }
- (void)drawerDidClose:(id)sender { (void)sender; [self setNeedsDisplay:YES]; }
@end
