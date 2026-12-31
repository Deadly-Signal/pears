// SPDX-License-Identifier: MIT
// Cross-link fixture for dragging session, info, registration, and rendering state.
#import <AppKit/NSDragging.h>
#import <AppKit/NSDraggingInfo.h>
#import <AppKit/NSDraggingItem.h>
#import <AppKit/NSDraggingSession.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSPasteboard.h>
#import <AppKit/NSView.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSValue.h>

@interface DragWriter : NSObject <NSPasteboardWriting>
@end
@implementation DragWriter
- (NSArray *)writableTypesForPasteboard:(NSPasteboard *)pasteboard
{
    (void)pasteboard;
    return @[@"public.text"];
}
- (id)pasteboardPropertyListForType:(NSString *)type
{
    return [type isEqualToString:@"public.text"] ? @"drag payload" : nil;
}
@end

@interface DragSource : NSObject <NSDraggingSource>
@property NSUInteger begins;
@property NSUInteger moves;
@property NSUInteger willEnds;
@property NSUInteger ends;
@property NSDragOperation mask;
@end
@implementation DragSource
- (NSDragOperation)draggingSession:(id)session
    sourceOperationMaskForDraggingContext:(NSDraggingContext)context
{
    (void)session;
    (void)context;
    return NSDragOperationCopy | NSDragOperationMove;
}
- (void)draggingSession:(id)session willBeginAtPoint:(NSPoint)point
{
    (void)session;
    (void)point;
    self.begins++;
}
- (void)draggingSession:(id)session movedToPoint:(NSPoint)point
{
    (void)session;
    (void)point;
    self.moves++;
}
- (void)draggingSession:(id)session willEndAtPoint:(NSPoint)point
              operation:(NSDragOperation)operation
{
    (void)session;
    (void)point;
    (void)operation;
    self.willEnds++;
}
- (void)draggingSession:(id)session endedAtPoint:(NSPoint)point
              operation:(NSDragOperation)operation
{
    (void)session;
    (void)point;
    self.mask = operation;
    self.ends++;
}
@end

@interface DropView : NSView
@property NSUInteger enters;
@end
@implementation DropView
- (NSDragOperation)draggingEntered:(id<NSDraggingInfo>)sender
{
    self.enters++;
    return sender.draggingSourceOperationMask & NSDragOperationCopy;
}
@end

int main(void)
{
    DragWriter *writer = [[DragWriter alloc] init];
    NSDraggingItem *item = [[NSDraggingItem alloc]
        initWithPasteboardWriter:writer frame:NSMakeRect(2, 3, 40, 20)
        contents:@"preview"];
    if (item.imageComponents.count != 1 ||
        !NSEqualRects(item.imageComponents[0].frame, item.draggingFrame))
        return 1;
    NSDictionary *snapshot = [item _snapshotForDraggingSession];
    if ([snapshot[@"imageComponents"] count] != 1 ||
        snapshot[@"item"] != writer ||
        !NSEqualRects([snapshot[@"frame"] rectValue], item.draggingFrame))
        return 1;

    NSDraggingInfo *info = [[NSDraggingInfo alloc]
        initWithPasteboard:[NSPasteboard pasteboardWithName:@"drag-info-test"]
        source:nil sourceMask:NSDragOperationCopy location:NSMakePoint(4, 5)
        sequenceNumber:81];
    if (!NSEqualPoints(info.draggingLocation, NSMakePoint(4, 5)) ||
        info.draggingSequenceNumber != 81 ||
        info.draggingSourceOperationMask != NSDragOperationCopy)
        return 2;

    DropView *view = [[DropView alloc]
        initWithFrame:NSMakeRect(0, 0, 100, 100)];
    [view registerForDraggedTypes:@[@"public.text"]];
    if (![view.registeredDraggedTypes containsObject:@"public.text"] ||
        [view draggingEntered:info] != NSDragOperationCopy ||
        view.enters != 1)
        return 3;
    [view unregisterDraggedTypes];
    if (view.registeredDraggedTypes.count != 0)
        return 4;

    DragSource *source = [[DragSource alloc] init];
    NSEvent *event = [NSEvent mouseEventWithType:NSEventTypeLeftMouseDown
        location:NSMakePoint(10, 11) modifierFlags:0 timestamp:0
        windowNumber:0 context:nil eventNumber:1 clickCount:1 pressure:1];
    NSDraggingSession *session = [view beginDraggingSessionWithItems:@[item]
        event:event source:source];
    if (session.draggingSequenceNumber == 0 || source.begins != 1 ||
        session.draggingPasteboard.pasteboardItems.count != 1 ||
        [session.draggingPasteboard stringForType:@"public.text"] == nil)
        return 5;
    NSPoint moved = NSMakePoint(15, 17);
    session.draggingLocation = moved;
    if (!NSEqualPoints(session.draggingLocation, moved) || source.moves != 1)
        return 6;
    [session _endDraggingSessionWithOperation:NSDragOperationMove];
    if (source.willEnds != 1 || source.ends != 1 ||
        source.mask != NSDragOperationMove)
        return 7;
    return 0;
}
