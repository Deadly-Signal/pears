// SPDX-License-Identifier: MIT
// Regression coverage for drag component updates and pasteboard owner promises.
#import <AppKit/NSDraggingItem.h>
#import <AppKit/NSDraggingImageComponent.h>
#import <AppKit/NSPasteboard.h>

@interface NSPasteboardBatchOwner : NSObject
@property (nonatomic) NSUInteger requests;
- (void)pasteboard:(NSPasteboard *)pasteboard provideDataForType:(NSString *)type;
@end

@implementation NSPasteboardBatchOwner
- (void)pasteboard:(NSPasteboard *)pasteboard provideDataForType:(NSString *)type
{
    self.requests++;
    [pasteboard setData:[[@"promised:" stringByAppendingString:type]
        dataUsingEncoding:4] forType:type];
}
@end

int main(void)
{
    NSDraggingItem *item = [[NSDraggingItem alloc]
        initWithPasteboardWriter:[[NSObject alloc] init]];
    NSObject *firstContents = [[NSObject alloc] init];
    [item setDraggingFrame:NSMakeRect(3.0, 4.0, 20.0, 30.0)
                  contents:firstContents];
    NSArray<NSDraggingImageComponent *> *components = item.imageComponents;
    if (components.count != 1 || components[0].contents != firstContents ||
        !NSEqualRects(components[0].frame, item.draggingFrame))
        return 1;

    NSRect nextFrame = NSMakeRect(8.0, 9.0, 40.0, 50.0);
    NSObject *nextContents = [[NSObject alloc] init];
    [item setDraggingFrame:nextFrame contents:nextContents];
    if (item.imageComponents.count != 1 ||
        item.imageComponents[0].contents != nextContents ||
        !NSEqualRects(item.imageComponents[0].frame, nextFrame))
        return 2;

    NSPasteboard *pasteboard = [NSPasteboard pasteboardWithName:
        @"NSDragPasteboardBatchFixture"];
    NSPasteboardBatchOwner *owner = [[NSPasteboardBatchOwner alloc] init];
    [pasteboard clearContents];
    long long beforeDeclare = pasteboard.changeCount;
    if ([pasteboard declareTypes:@[@"org.pears.promise"] owner:owner] !=
        beforeDeclare + 1)
        return 3;
    long long declaredCount = pasteboard.changeCount;
    NSData *promised = [pasteboard dataForType:@"org.pears.promise"];
    if (promised == nil || owner.requests != 1 ||
        pasteboard.changeCount != declaredCount)
        return 4;
    if ([pasteboard dataForType:@"org.pears.promise"] != promised ||
        owner.requests != 1)
        return 5;
    long long beforeNewType = pasteboard.changeCount;
    if (![pasteboard setString:@"other" forType:@"org.pears.direct"] ||
        pasteboard.changeCount != beforeNewType + 1)
        return 6;
    long long beforeReplacement = pasteboard.changeCount;
    if (![pasteboard setString:@"replacement" forType:@"org.pears.direct"] ||
        pasteboard.changeCount != beforeReplacement)
        return 7;
    [pasteboard releaseGlobally];
    return 0;
}
