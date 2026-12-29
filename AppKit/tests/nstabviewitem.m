// SPDX-License-Identifier: MIT
// Cross-link NSTabViewItem's model state with the view, image, and color slices.
#import <AppKit/NSTabViewItem.h>

int main(void)
{
    NSTabViewItem *item = [[NSTabViewItem alloc] initWithIdentifier:@"settings"];
    NSView *view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 80, 40)];
    NSView *responder = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 1, 1)];
    NSImage *image = [[NSImage alloc] init];
    NSColor *color = [NSColor redColor];

    if (item == nil || ![item.identifier isEqual:@"settings"])
        return 1;
    item.label = @"General";
    item.view = view;
    item.image = image;
    item.color = color;
    item.initialFirstResponder = responder;
    item.toolTip = @"General preferences";
    if (![item.label isEqual:@"General"] || item.view != view ||
        item.image != image || item.color != color ||
        item.initialFirstResponder != responder ||
        ![item.toolTip isEqual:@"General preferences"])
        return 2;
    [item _setTabEnabled:0];
    [item _setTabEnabled:1];
    return 0;
}
