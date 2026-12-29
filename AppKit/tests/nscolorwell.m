// SPDX-License-Identifier: MIT
// Cross-link and exercise NSColorWell state alongside the NSControl slice.
#import <AppKit/NSColorWell.h>
#import <AppKit/NSColor.h>

int main(void)
{
    NSColorWell *well = [[NSColorWell alloc] initWithFrame:NSMakeRect(0, 0, 24, 24)];
    NSColor *color = [NSColor colorWithCalibratedRed:0.2 green:0.4 blue:0.6 alpha:1.0];
    if (well == nil || !well.isEnabled || !well.isBordered || well.isActive)
        return 1;
    well.color = color;
    if (well.color != color && well.color.redComponent != color.redComponent)
        return 2;
    well.bordered = NO;
    [well activate:YES];
    if (well.isBordered || !well.isActive || well.objectValue == nil)
        return 3;
    well.enabled = NO;
    return well.isActive ? 4 : 0;
}
