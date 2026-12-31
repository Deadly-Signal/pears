// SPDX-License-Identifier: MIT
#import <AppKit/NSDraggingInfo.h>
#import <AppKit/NSDraggingItem.h>
#import <AppKit/NSPasteboard.h>
#import <AppKit/NSPasteboardItem.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSNull.h>
#import <objc/runtime.h>

static char NSDraggingInfoStateKey;

static NSMutableDictionary *NSDraggingInfoState(NSDraggingInfo *info)
{
    NSMutableDictionary *state = objc_getAssociatedObject(info,
        &NSDraggingInfoStateKey);
    if (state == nil) {
        state = [[NSMutableDictionary alloc] init];
        objc_setAssociatedObject(info, &NSDraggingInfoStateKey, state,
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

@implementation NSDraggingInfo

- (instancetype)initWithPasteboard:(NSPasteboard *)pasteboard
                            source:(id)source
                        sourceMask:(NSDragOperation)sourceMask
                          location:(NSPoint)location
                     sequenceNumber:(NSInteger)sequenceNumber
{
    self = [super init];
    if (self != nil) {
        NSMutableDictionary *state = NSDraggingInfoState(self);
        state[@"pasteboard"] = pasteboard ?: [NSNull null];
        state[@"source"] = source ?: [NSNull null];
        state[@"mask"] = @(sourceMask);
        state[@"location"] = [NSValue valueWithPoint:location];
        state[@"sequence"] = @(sequenceNumber);
        state[@"validItems"] = @(-1);
        state[@"formation"] = @(NSDraggingFormationDefault);
        state[@"animates"] = @YES;
        state[@"spring"] = @NO;
    }
    return self;
}

- (NSPasteboard *)draggingPasteboard
{
    id value = NSDraggingInfoState(self)[@"pasteboard"];
    return value == [NSNull null] ? nil : value;
}

- (NSPoint)draggingLocation
{
    return [NSDraggingInfoState(self)[@"location"] pointValue];
}

- (NSWindow *)draggingDestinationWindow
{
    id window = NSDraggingInfoState(self)[@"window"];
    return window == [NSNull null] ? nil : window;
}

- (id)draggingSource
{
    id value = NSDraggingInfoState(self)[@"source"];
    return value == [NSNull null] ? nil : value;
}

- (NSDragOperation)draggingSourceOperationMask
{
    return [NSDraggingInfoState(self)[@"mask"] unsignedLongLongValue];
}

- (NSDraggingFormation)draggingFormation
{
    return (NSDraggingFormation)[NSDraggingInfoState(self)[@"formation"] integerValue];
}

- (NSInteger)draggingSequenceNumber
{
    return [NSDraggingInfoState(self)[@"sequence"] integerValue];
}

- (BOOL)animatesToDestination
{
    return [NSDraggingInfoState(self)[@"animates"] boolValue];
}

- (NSInteger)numberOfValidItemsForDrop
{
    NSInteger count = [NSDraggingInfoState(self)[@"validItems"] integerValue];
    return count < 0 ? (NSInteger)self.draggingPasteboard.pasteboardItems.count : count;
}

- (BOOL)springLoadingHighlight
{
    return [NSDraggingInfoState(self)[@"spring"] boolValue];
}

- (id)localContext
{
    id value = NSDraggingInfoState(self)[@"localContext"];
    return value == [NSNull null] ? nil : value;
}

- (NSArray *)localItems
{
    id value = NSDraggingInfoState(self)[@"localItems"];
    return value == [NSNull null] ? nil : value;
}

- (NSPoint)draggingLocationInWindow:(NSWindow *)window
{
    NSWindow *sourceWindow = self.draggingDestinationWindow;
    if (window == nil || sourceWindow == nil || window == sourceWindow)
        return self.draggingLocation;
    return [window convertPointFromScreen:
        [sourceWindow convertPointToScreen:self.draggingLocation]];
}

- (NSPoint)draggingLocationOnScreen
{
    NSWindow *window = self.draggingDestinationWindow;
    return window == nil ? self.draggingLocation :
        [window convertPointToScreen:self.draggingLocation];
}

- (void)resetSpringLoading
{
    NSDraggingInfoState(self)[@"spring"] = @NO;
}

- (void)_setDraggingDestinationWindow:(NSWindow *)window
{
    NSDraggingInfoState(self)[@"window"] = window ?: [NSNull null];
}

- (void)_setDraggingLocation:(NSPoint)location
{
    NSDraggingInfoState(self)[@"location"] = [NSValue valueWithPoint:location];
}

- (void)_setLocalContext:(id)context items:(NSArray *)items
{
    NSMutableDictionary *state = NSDraggingInfoState(self);
    state[@"localContext"] = context ?: [NSNull null];
    state[@"localItems"] = items ?: [NSNull null];
}

- (void)_setValidItemsForDrop:(NSInteger)count
{
    NSDraggingInfoState(self)[@"validItems"] = @(count);
}

- (void)enumerateDraggingItemsWithOptions:(NSDraggingItemEnumerationOptions)options
                                  forView:(NSView *)view
                                  classes:(NSArray *)classes
                            searchOptions:(NSDictionary *)searchOptions
                               usingBlock:(void (^)(NSDraggingItem *, NSInteger,
                                                    BOOL *))block
{
    (void)view;
    (void)searchOptions;
    if (block == nil)
        return;
    NSArray *items = self.draggingPasteboard.pasteboardItems ?: @[];
    // TODO: Apply searchOptions and image-clear/concurrent enumeration flags.
    BOOL stop = NO;
    NSInteger index = 0;
    for (id item in items) {
        if (classes.count != 0) {
            BOOL matches = NO;
            for (Class candidate in classes)
                if ([item isKindOfClass:candidate]) {
                    matches = YES;
                    break;
                }
            if (!matches) {
                index++;
                continue;
            }
        }
        NSDraggingItem *draggingItem = [[NSDraggingItem alloc]
            _initWithPasteboardItem:item localItem:nil];
        block(draggingItem, index++, &stop);
        if (stop)
            break;
    }
    (void)options;
}

@end
