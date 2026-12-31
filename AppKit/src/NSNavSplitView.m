// SPDX-License-Identifier: MIT
#import <AppKit/NSNavSplitView.h>

@implementation NSNavSplitView
- (void)drawDividerInRect:(NSRect)rect
{
    // Keep navigation splitters visually unobtrusive while honoring superclass
    // divider behavior when the host supplies a concrete style.
    [super drawDividerInRect:rect];
    // TODO: Verify the navigation-specific divider appearance against Tahoe.
}
@end
