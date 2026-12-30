// SPDX-License-Identifier: MIT
// Cross-link NSTabViewItem's model state with the view, image, and color slices.
#import <AppKit/NSTabViewItem.h>
#import <AppKit/NSTabView.h>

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
    NSMutableString *mutableTip = [NSMutableString stringWithString:@"General"];
    item.toolTip = mutableTip;
    [mutableTip appendString:@" preferences"];
    if (![item.toolTip isEqual:@"General"])
        return 10;
    item.toolTip = nil;
    if (item.toolTip != nil)
        return 11;
    item.toolTip = @"General preferences";
    [item _setTabEnabled:0];
    if (item.isTabEnabled)
        return 3;
    [item _setTabEnabled:0];
    if (item.isTabEnabled)
        return 4;
    [item _setTabEnabled:1];
    if (!item.isTabEnabled)
        return 5;

    NSTabView *tabView = [[NSTabView alloc] initWithFrame:NSMakeRect(0, 0, 100, 80)];
    NSTabViewItem *other = [[NSTabViewItem alloc] initWithIdentifier:@"other"];
    [tabView addTabViewItem:item];
    [tabView addTabViewItem:other];
    [tabView setNeedsDisplay:NO];
    item.label = @"General";
    if (tabView.needsDisplay)
        return 8;
    item.label = @"Advanced";
    if (!tabView.needsDisplay || ![item.label isEqual:@"Advanced"])
        return 9;
    [tabView selectTabViewItem:item];
    [item setTabEnabled:NO];
    if (item.isTabEnabled || tabView.selectedTabViewItem != nil)
        return 6;
    [item setTabEnabled:YES];
    if (!item.isTabEnabled || tabView.selectedTabViewItem != nil)
        return 7;
    return 0;
}
