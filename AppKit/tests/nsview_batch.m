// SPDX-License-Identifier: MIT
// Focused regression checks for view hierarchy and corner behavior.
#import <AppKit/NSView.h>
#import <AppKit/NSViewCornerConfiguration.h>

int main(void)
{
    NSView *root = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 100, 100)];
    NSView *child = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 40, 40)];
    [child setCornerConfiguration:
        [NSViewCornerConfiguration configurationWithUniformRadius:
            [_NSCornerRadius fixedRadius:20]]];
    [root addSubview:child];
    root.ignoresMouseEvents = YES;
    if ([root hitTest:NSMakePoint(2, 2)] != nil)
        return 1;
    if ([root hitTest:NSMakePoint(20, 20)] != child)
        return 2;
    [root setFrameSize:NSMakeSize(120, 100)];
    if (root.bounds.size.width != 120)
        return 3;
    return 0;
}
