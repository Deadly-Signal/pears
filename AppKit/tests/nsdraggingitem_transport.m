// SPDX-License-Identifier: MIT
// Exercises pasteboard transport snapshots and image geometry normalization.
#import <AppKit/NSDraggingItem.h>
#import <AppKit/NSPasteboard.h>
#import <AppKit/NSImage.h>
#include <math.h>

int main(void)
{
    NSPasteboard *pasteboard = [NSPasteboard pasteboardWithName:
        @"NSDraggingItemTransportFixture"];
    if (pasteboard == nil)
        return 1;
    [pasteboard clearContents];
    if (![pasteboard setString:@"first-value" forType:@"public.text"])
        return 2;

    NSDraggingItem *item = [[NSDraggingItem alloc]
        initWithPasteboardWriter:[[NSObject alloc] init]];
    item.draggingPasteboard = pasteboard;
    NSDictionary *snapshot = item.draggingPasteboardSnapshot;
    if (![[snapshot objectForKey:@"public.text"] isEqual:@"first-value"])
        return 3;
    [pasteboard setString:@"later-value" forType:@"public.text"];
    if (![[item.draggingPasteboardSnapshot objectForKey:@"public.text"]
            isEqual:@"first-value"])
        return 4;
    item.draggingPasteboard = nil;
    if ([item.draggingPasteboardSnapshot count] != 0)
        return 5;

    NSDraggingImageComponent *component =
        [NSDraggingImageComponent draggingImageComponentWithKey:@"geometry"];
    NSRect invalid = NSMakeRect(4.0, 5.0, NAN, -3.0);
    component.frame = invalid;
    if (component.frame.origin.x != 4.0 || component.frame.origin.y != 5.0 ||
        component.frame.size.width != 0.0 ||
        component.frame.size.height != 0.0)
        return 6;

    NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(23.0, 17.0)];
    NSRect supplied = NSMakeRect(11.0, 13.0, 99.0, 88.0);
    [item setDraggingFrame:supplied contents:image];
    if (item.draggingFrame.origin.x != 11.0 ||
        item.draggingFrame.origin.y != 13.0 ||
        item.draggingFrame.size.width != 23.0 ||
        item.draggingFrame.size.height != 17.0)
        return 7;
    NSArray<NSDraggingImageComponent *> *components = item.imageComponents;
    if (components.count != 1 ||
        !NSEqualRects(components[0].frame, item.draggingFrame) ||
        components[0].contents != image)
        return 8;
    return 0;
}
