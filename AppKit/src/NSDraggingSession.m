// SPDX-License-Identifier: MIT
#import <AppKit/NSDraggingSession.h>
#import <AppKit/NSDragging.h>
#import <AppKit/NSDraggingItem.h>
#import <AppKit/NSDraggingInfo.h>
#import <AppKit/NSPasteboard.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSString.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char NSDraggingSessionLocationKey;
static char NSDraggingSessionFormationKey;
static char NSDraggingSessionSequenceKey;
static char NSDraggingSessionItemsKey;
static char NSDraggingSessionMaskKey;
static char NSDraggingSessionIgnoresModifiersKey;
static char NSDraggingSessionEndedKey;
static unsigned long long NSDraggingSessionNextSequence;

@interface NSDraggingInfo (NSDraggingSessionConfiguration)
- (void)_setDraggingDestinationWindow:(NSWindow *)window;
- (void)_setDraggingLocation:(NSPoint)location;
- (void)_setLocalContext:(id)context items:(NSArray *)items;
- (void)_setValidItemsForDrop:(NSInteger)count;
@end

@interface NSObject (NSDraggingSessionSource)
- (NSDragOperation)draggingSession:(NSDraggingSession *)session
    sourceOperationMaskForDraggingContext:(NSDraggingContext)context;
- (BOOL)ignoreModifierKeysForDraggingSession:(NSDraggingSession *)session;
- (void)draggingSession:(NSDraggingSession *)session willBeginAtPoint:(NSPoint)point;
- (void)draggingSession:(NSDraggingSession *)session movedToPoint:(NSPoint)point;
- (void)draggingSession:(NSDraggingSession *)session endedAtPoint:(NSPoint)point
              operation:(NSDragOperation)operation;
- (void)draggingSession:(NSDraggingSession *)session willEndAtPoint:(NSPoint)point
              operation:(NSDragOperation)operation;
@end

@interface NSDraggingSession ()
- (instancetype)_initWithItems:(NSArray *)items event:(NSEvent *)event
                         source:(id<NSDraggingSource>)source;
- (void)_finishWithOperation:(NSDragOperation)operation cancelled:(BOOL)cancelled;
@end

@implementation NSDraggingSession
- (id)source { return _source; }
- (id)localContext { return _localContext; }
- (void)setLocalContext:(id)value { _localContext = value; }
- (NSPoint)startLocation { return _startLocation; }
- (void)setStartLocation:(NSPoint)value { _startLocation = value; }
- (NSPoint)draggingLocation
{
    NSValue *value = objc_getAssociatedObject(self, &NSDraggingSessionLocationKey);
    return value != nil ? [value pointValue] : _startLocation;
}
- (void)setDraggingLocation:(NSPoint)value
{
    objc_setAssociatedObject(self, &NSDraggingSessionLocationKey,
        [NSValue valueWithPoint:value], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (![objc_getAssociatedObject(self, &NSDraggingSessionEndedKey) boolValue] &&
        [_source respondsToSelector:@selector(draggingSession:movedToPoint:)])
        [_source draggingSession:self movedToPoint:value];
}
- (NSPoint)draggingImageOffset { return _offset; }
- (void)setDraggingImageOffset:(NSPoint)value { _offset = value; }
- (NSArray *)localItemObjects { return _localItemObjects; }
- (void)setLocalItemObjects:(NSArray *)value { _localItemObjects = [value copy]; }
- (long long)draggingFormation
{
    return [objc_getAssociatedObject(self, &NSDraggingSessionFormationKey) longLongValue];
}
- (void)setDraggingFormation:(long long)value
{
    objc_setAssociatedObject(self, &NSDraggingSessionFormationKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (signed char)animatesToStartingPositionsOnCancelOrFail { return _animatesOnCancelOrFail; }
- (void)setAnimatesToStartingPositionsOnCancelOrFail:(signed char)value { _animatesOnCancelOrFail = value != 0; }
- (NSPasteboard *)draggingPasteboard { return _pboard; }
- (long long)draggingSequenceNumber
{
    return [objc_getAssociatedObject(self, &NSDraggingSessionSequenceKey) longLongValue];
}

- (instancetype)_initWithItems:(NSArray *)items event:(NSEvent *)event
                         source:(id<NSDraggingSource>)source
{
    self = [super init];
    if (self == nil)
        return nil;
    _source = source;
    NSWindow *window = [event respondsToSelector:@selector(window)] ?
        [event window] : nil;
    NSPoint location = [event respondsToSelector:@selector(locationInWindow)] ?
        [event locationInWindow] : NSZeroPoint;
    _startLocation = window == nil ? location : [window convertPointToScreen:location];
    objc_setAssociatedObject(self, &NSDraggingSessionLocationKey,
        [NSValue valueWithPoint:_startLocation], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    @synchronized ([NSDraggingSession class]) {
        NSDraggingSessionNextSequence++;
        if (NSDraggingSessionNextSequence == 0)
            NSDraggingSessionNextSequence++;
        objc_setAssociatedObject(self, &NSDraggingSessionSequenceKey,
            @(NSDraggingSessionNextSequence), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    NSString *name = [NSString stringWithFormat:@"NSDraggingSession-%lld",
        self.draggingSequenceNumber];
    _pboard = [NSPasteboard pasteboardWithName:name];
    [_pboard clearContents];
    NSMutableArray *writers = [[NSMutableArray alloc] init];
    NSMutableArray *localObjects = [[NSMutableArray alloc] init];
    for (id value in items ?: @[]) {
        NSDraggingItem *item = value;
        if (![item isKindOfClass:[NSDraggingItem class]])
            continue;
        [writers addObject:item.item];
        [localObjects addObject:item.localObject ?: [NSNull null]];
    }
    if (writers.count != 0)
        [_pboard writeObjects:writers];
    for (id value in items ?: @[])
        if ([value isKindOfClass:[NSDraggingItem class]]) {
            NSDraggingItem *item = value;
            item.draggingPasteboard = _pboard;
            [item _snapshotForDraggingSession];
        }
    self.localItemObjects = localObjects;
    objc_setAssociatedObject(self, &NSDraggingSessionItemsKey, [items copy],
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    NSDragOperation mask = NSDragOperationEvery;
    if ([source respondsToSelector:
            @selector(draggingSession:sourceOperationMaskForDraggingContext:)])
        mask = [source draggingSession:self
            sourceOperationMaskForDraggingContext:NSDraggingContextWithinApplication];
    objc_setAssociatedObject(self, &NSDraggingSessionMaskKey, @(mask),
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    BOOL ignoresModifiers = [source respondsToSelector:
        @selector(ignoreModifierKeysForDraggingSession:)] &&
        [source ignoreModifierKeysForDraggingSession:self];
    objc_setAssociatedObject(self, &NSDraggingSessionIgnoresModifiersKey,
        @(ignoresModifiers), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if ([source respondsToSelector:@selector(draggingSession:willBeginAtPoint:)])
        [source draggingSession:self willBeginAtPoint:_startLocation];
    return self;
}

- (void)_finishWithOperation:(NSDragOperation)operation cancelled:(BOOL)cancelled
{
    if ([objc_getAssociatedObject(self, &NSDraggingSessionEndedKey) boolValue])
        return;
    objc_setAssociatedObject(self, &NSDraggingSessionEndedKey, @YES,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSArray *items = objc_getAssociatedObject(self, &NSDraggingSessionItemsKey);
    for (NSDraggingItem *item in items)
        [item _endDraggingSession];
    operation &= [objc_getAssociatedObject(self, &NSDraggingSessionMaskKey)
        unsignedLongLongValue];
    if ([self.source respondsToSelector:
            @selector(draggingSession:willEndAtPoint:operation:)])
        [self.source draggingSession:self willEndAtPoint:self.draggingLocation
            operation:cancelled ? NSDragOperationNone : operation];
    if ([self.source respondsToSelector:
            @selector(draggingSession:endedAtPoint:operation:)])
        [self.source draggingSession:self endedAtPoint:self.draggingLocation
            operation:cancelled ? NSDragOperationNone : operation];
}

- (void)_endDraggingSessionWithOperation:(long long)operation
{
    [self _finishWithOperation:(NSDragOperation)operation cancelled:NO];
}

- (void)_cancelDraggingSession
{
    [self _finishWithOperation:NSDragOperationNone cancelled:YES];
}

- (void)dealloc
{
    [self _finishWithOperation:NSDragOperationNone cancelled:YES];
}
@end
