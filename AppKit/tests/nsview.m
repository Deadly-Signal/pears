// SPDX-License-Identifier: MIT
// Focused checks for geometry-driven corner invalidation.
#import <AppKit/NSView.h>

@interface NSView (PearsCornerFixture)
- (void)_setObservingEffectiveCornerConfiguration:(BOOL)observing;
@end

int main(void)
{
    NSView *container = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 100, 80)];
    NSView *dependent = [[NSView alloc] initWithFrame:NSMakeRect(5, 5, 30, 20)];
    NSView *independent = [[NSView alloc] initWithFrame:NSMakeRect(5, 5, 30, 20)];
    [container addSubview:dependent];
    [container addSubview:independent];
    [dependent _setObservingEffectiveCornerConfiguration:YES];
    [dependent setNeedsDisplay:NO];
    [independent setNeedsDisplay:NO];

    [container setFrameSize:NSMakeSize(120, 60)];
    if (!dependent.needsDisplay || independent.needsDisplay)
        return 1;

    [dependent setNeedsDisplay:NO];
    [independent setNeedsDisplay:NO];
    [container setFrameOrigin:NSMakePoint(10, 15)];
    if (!dependent.needsDisplay || independent.needsDisplay)
        return 1;
    return 0;
}
