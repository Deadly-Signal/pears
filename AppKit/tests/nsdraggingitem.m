// SPDX-License-Identifier: MIT
// Validates drag-item value state only; no drag session or rendering is tested.
#import <AppKit/NSDraggingItem.h>
#include <math.h>

int main(void)
{
    NSObject *writer = [[NSObject alloc] init];
    id contents = [[NSObject alloc] init];
    NSRect frame = NSMakeRect(10.0, 20.0, 80.0, 40.0);
    NSDraggingItem *item = [[NSDraggingItem alloc]
        initWithPasteboardWriter:writer frame:frame contents:contents];
    if (item.item != writer || !NSEqualRects(item.draggingFrame, frame) ||
        item.imageComponents.count != 1 ||
        item.imageComponents[0].contents != contents ||
        !NSEqualRects(item.imageComponents[0].frame, frame))
        return 1;

    NSObject *pasteboardItem = [[NSObject alloc] init];
    NSObject *localPasteboardItem = [[NSObject alloc] init];
    NSDraggingItem *initializedItem = [[NSDraggingItem alloc]
        _initWithPasteboardItem:pasteboardItem localItem:localPasteboardItem];
    if (initializedItem.item != pasteboardItem ||
        initializedItem.localObject != localPasteboardItem)
        return 12;

    // The pasteboard accessor is independently retained state; it does not
    // replace the original writer/item payload.
    NSObject *draggingPasteboard = [[NSObject alloc] init];
    initializedItem.draggingPasteboard = draggingPasteboard;
    if (initializedItem.draggingPasteboard != draggingPasteboard ||
        initializedItem.item != pasteboardItem)
        return 17;
    initializedItem.draggingPasteboard = nil;
    if (initializedItem.draggingPasteboard != nil ||
        initializedItem.item != pasteboardItem)
        return 18;

    // Item-owned state, including a copied provider block, is released when
    // the drag item is torn down.
    __block BOOL releasedItem = NO;
    __block BOOL releasedLocalObject = NO;
    __block BOOL releasedComponent = NO;
    __block BOOL releasedProviderCapture = NO;
    @autoreleasepool {
        NSObject *ownedItem = [[NSObject alloc] init];
        NSObject *ownedLocalObject = [[NSObject alloc] init];
        NSDraggingImageComponent *ownedComponent =
            [NSDraggingImageComponent draggingImageComponentWithKey:@"owned"];
        NSObject *providerCapture = [[NSObject alloc] init];
        NSDraggingItem *ownedDragItem =
            [[NSDraggingItem alloc] initWithPasteboardWriter:ownedItem];
        ownedDragItem.localObject = ownedLocalObject;
        ownedDragItem.imageComponents = @[ownedComponent];
        ownedDragItem.imageComponentsProvider =
            ^NSArray<NSDraggingImageComponent *> *{
                (void)providerCapture;
                return @[ownedComponent];
            };
        __weak NSObject *weakItem = ownedItem;
        __weak NSObject *weakLocalObject = ownedLocalObject;
        __weak NSDraggingImageComponent *weakComponent = ownedComponent;
        __weak NSObject *weakProviderCapture = providerCapture;
        ownedItem = nil;
        ownedLocalObject = nil;
        ownedComponent = nil;
        providerCapture = nil;
        ownedDragItem = nil;
        releasedItem = weakItem == nil;
        releasedLocalObject = weakLocalObject == nil;
        releasedComponent = weakComponent == nil;
        releasedProviderCapture = weakProviderCapture == nil;
    }
    if (!releasedItem || !releasedLocalObject || !releasedComponent ||
        !releasedProviderCapture)
        return 16;

    NSObject *local = [[NSObject alloc] init];
    item.localObject = local;
    item.draggingFrame = NSMakeRect(0.0, 0.0, 20.0, 20.0);
    if (item.localObject != local || item.draggingFrame.size.width != 20.0)
        return 2;
    NSRect negativeExtentFrame = NSMakeRect(3.0, 4.0, -8.0, -2.0);
    item.draggingFrame = negativeExtentFrame;
    if (item.draggingFrame.origin.x != 3.0 ||
        item.draggingFrame.origin.y != 4.0 ||
        item.draggingFrame.size.width != 0.0 ||
        item.draggingFrame.size.height != 0.0)
        return 13;
    item.draggingFrame = NSMakeRect(1.0, 2.0, NAN, INFINITY);
    if (item.draggingFrame.size.width != 0.0 ||
        !isinf(item.draggingFrame.size.height))
        return 19;
    item.draggingFrame = NSMakeRect(0.0, 0.0, 20.0, 20.0);

    NSDraggingImageComponent *component =
        [NSDraggingImageComponent draggingImageComponentWithKey:@"preview"];
    component.contents = contents;
    component.frame = frame;
    item.imageComponents = @[component];
    if (item.imageComponents[0] != component ||
        ![component.key isEqualToString:@"preview"] ||
        component.image != contents)
        return 3;
    __block NSUInteger providerCalls = 0;
    item.imageComponents = nil;
    item.imageComponentsProvider = ^NSArray<NSDraggingImageComponent *> *{
        providerCalls++;
        return @[component];
    };
    if (item.imageComponents.count != 1 || item.imageComponents[0] != component)
        return 4;
    if (providerCalls != 1 || item.imageComponents.count != 1 || providerCalls != 1)
        return 5;
    NSMutableArray<NSDraggingImageComponent *> *mutableComponents =
        [NSMutableArray arrayWithObject:component];
    item.imageComponents = mutableComponents;
    [mutableComponents removeAllObjects];
    if (item.imageComponents.count != 1 || item.imageComponents[0] != component)
        return 14;

    // Replacing resolved components must take precedence over a retained
    // provider; assigning nil returns the item to lazy-provider behavior.
    NSDraggingImageComponent *replacementComponent =
        [NSDraggingImageComponent draggingImageComponentWithKey:@"replacement"];
    item.imageComponents = @[replacementComponent];
    if (item.imageComponents.count != 1 ||
        item.imageComponents[0] != replacementComponent || providerCalls != 1)
        return 9;
    item.imageComponents = nil;
    if (item.imageComponents.count != 1 ||
        item.imageComponents[0] != component || providerCalls != 2)
        return 10;

    // A provider returning nil is resolved to an empty array and invoked once.
    item.imageComponentsProvider = ^NSArray<NSDraggingImageComponent *> *{
        providerCalls++;
        return nil;
    };
    item.imageComponents = nil;
    if (item.imageComponents.count != 0 || providerCalls != 3 ||
        item.imageComponents.count != 0 || providerCalls != 3)
        return 11;

    // The frame-only setter changes item geometry without rebuilding explicit
    // image components; component replacement is owned by the contents setter.
    NSRect replacementFrame = NSMakeRect(4.0, 5.0, 30.0, 12.0);
    item.imageComponents = @[component];
    item.draggingFrame = replacementFrame;
    if (!NSEqualRects(item.draggingFrame, replacementFrame) ||
        item.imageComponents.count != 1 || item.imageComponents[0] != component)
        return 6;

    // Supplying contents installs a lazy provider. The provider captures the
    // supplied contents and normalized frame and resolves only on demand.
    id replacementContents = [[NSObject alloc] init];
    [item setDraggingFrame:frame contents:replacementContents];
    if (item.imageComponentsProvider == nil)
        return 15;
    if (item.imageComponents.count != 1 ||
        item.imageComponents[0] == component ||
        item.imageComponents[0].contents != replacementContents ||
        !NSEqualRects(item.imageComponents[0].frame, frame))
        return 7;

    // Nil contents is also represented by the canonical generated component.
    [item setDraggingFrame:replacementFrame contents:nil];
    if (!NSEqualRects(item.draggingFrame, replacementFrame) ||
        item.imageComponents.count != 1 ||
        item.imageComponents[0].contents != nil ||
        !NSEqualRects(item.imageComponents[0].frame, replacementFrame))
        return 8;
    return 0;
}
