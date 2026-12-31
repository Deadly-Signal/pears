// SPDX-License-Identifier: MIT
#import <AppKit/NSSuggestionItem.h>
#import <AppKit/NSItemBadge.h>
#import <AppKit/NSHMDDisplayLink.h>
#import <AppKit/NSFileActionsPopoverController.h>

int main(void) {
    NSSuggestionItem *item = [[NSSuggestionItem alloc] initWithRepresentedValue:@"value" title:@"Title"];
    NSSuggestionItemSection *section = [[NSSuggestionItemSection alloc] initWithTitle:@"Section" items:@[item]];
    NSSuggestionItemResponse *response = [[NSSuggestionItemResponse alloc] initWithItemSections:@[section]];
    if (![item.title isEqualToString:@"Title"] || response.itemSections.count != 1)
        return 1;
    if (![[(NSSuggestionItemResponse *)[response copy] itemSections] isEqual:response.itemSections])
        return 2;

    NSItemBadge *badge = [NSItemBadge badgeWithCount:42];
    if (![badge.stringValue isEqualToString:@"42"] || ![[NSItemBadge indicatorBadge].stringValue isEqualToString:@""])
        return 3;

    NSHMDDevice *device = [[NSHMDDevice alloc] initWithSLSHMD:NULL];
    NSHMDIOSurfaceSession *session = [[NSHMDIOSurfaceSession alloc] initWithDevice:device error:NULL];
    if (device.isAvailable || session.isValid || [session nextDrawable] != nil)
        return 4;

    NSFileActionsPopoverController *controller = [[NSFileActionsPopoverController alloc]
        initWithFileURL:[NSURL URLWithString:@"file:///example"] delegate:nil];
    if (controller.popover == nil || controller.initialViewBridgeInfo[@"fileURL"] == nil)
        return 5;
    return 0;
}
