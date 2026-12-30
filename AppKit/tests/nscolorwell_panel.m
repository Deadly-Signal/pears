// SPDX-License-Identifier: MIT
// Focused interaction checks for the color well and its shared panel.
#import <AppKit/NSColorWell.h>
#import <AppKit/NSColorPanel.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSView.h>
#import <objc/runtime.h>

@interface NSColorWellPanelProbe : NSObject {
@public
    NSUInteger changes;
}
- (void)changed:(id)sender;
@end

@implementation NSColorWellPanelProbe
- (void)changed:(id)sender { (void)sender; changes++; }
@end

int main(void)
{
    NSColorPanel *panel = [NSColorPanel sharedColorPanel];
    NSColorWell *first = [[NSColorWell alloc] initWithFrame:NSMakeRect(0, 0, 30, 30)];
    NSColorWell *second = [[NSColorWell alloc] initWithFrame:NSMakeRect(35, 0, 30, 30)];
    NSColorWellPanelProbe *probe = [[NSColorWellPanelProbe alloc] init];
    first.target = probe;
    first.action = @selector(changed:);
    first.supportsAlpha = YES;
    [first activate:YES];
    [second activate:YES];
    if (!first.isActive || !second.isActive || panel.target != second)
        return 1;

    NSColor *newColor =
        [NSColor colorWithCalibratedRed:0.22 green:0.44 blue:0.66 alpha:0.8];
    panel.color = newColor;
    if (first.color.redComponent != newColor.redComponent ||
        second.color.redComponent != newColor.redComponent || probe->changes != 0)
        return 2;
    [second deactivate];
    if (panel.target != first || !first.isActive)
        return 3;

    first.colorWellStyle = 2;
    first.showsMixedState = YES;
    first.image = nil;
    [first setNeedsDisplay:YES];
    if (!first.showsMixedState || first.colorWellStyle != 2)
        return 4;
    [first deactivate];
    if (panel.target != nil || first.isActive)
        return 5;

    [panel setFrame:NSMakeRect(10, 20, 360, 250) display:NO];
    if (panel.contentView.bounds.size.width <= 0 ||
        panel.contentView.bounds.size.height <= 0)
        return 6;
    return 0;
}
