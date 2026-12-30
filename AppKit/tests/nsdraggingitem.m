// SPDX-License-Identifier: MIT
// Validates drag-item value state only; no drag session or rendering is tested.
#import <AppKit/NSDraggingItem.h>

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

    NSObject *local = [[NSObject alloc] init];
    item.localObject = local;
    item.draggingFrame = NSMakeRect(0.0, 0.0, 20.0, 20.0);
    if (item.localObject != local || item.draggingFrame.size.width != 20.0)
        return 2;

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
    return 0;
}
