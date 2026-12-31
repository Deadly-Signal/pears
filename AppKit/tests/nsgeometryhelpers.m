// SPDX-License-Identifier: MIT
#import <AppKit/NSCornerStyle.h>
#import <AppKit/NSViewLayoutRegion.h>
#import <AppKit/NSViewHostingTraits.h>

int main(void)
{
    NSFixedCornerStyle *fixed = (NSFixedCornerStyle *)[NSCornerStyle fixedWithRadius:9.0];
    if (fixed.radius != 9.0 || [fixed _isDependentOnOwnGeometry]) return 1;
    NSRect child = NSMakeRect(10.0, 10.0, 80.0, 80.0);
    NSRect parent = NSMakeRect(0.0, 0.0, 100.0, 100.0);
    NSCornerStyle *concentric = [NSCornerStyle containerConcentric];
    if ([concentric _resolvedRadiusForCorner:1 subviewRect:child containerRect:parent
                       containerCornerRadius:24.0 isFlipped:0] != 14.0) return 2;
    NSViewLayoutRegion *region = [NSViewLayoutRegion safeAreaLayoutRegionWithCornerAdaptation:3];
    if (region._area != 0 || region._adaptivityAxis != 3) return 3;
    NSViewHostingTraits *traits = [[NSViewHostingTraits alloc] init];
    traits.hostingBounds = child;
    traits.displayScale = 2.0;
    NSViewHostingTraits *copy = [traits copy];
    if (!NSEqualRects(copy.hostingBounds, child) || copy.displayScale != 2.0) return 4;
    return 0;
}
