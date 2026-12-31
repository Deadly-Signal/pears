// SPDX-License-Identifier: MIT
#import <AppKit/NSDragging.h>
#import <AppKit/NSDraggingSession.h>
#import <AppKit/NSDraggingInfo.h>
#import <AppKit/NSPasteboard.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSView.h>
#import <Foundation/NSMutableSet.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSNull.h>
#import <objc/runtime.h>

@interface NSDraggingSession (NSViewDraggingConstruction)
- (instancetype)_initWithItems:(NSArray *)items event:(NSEvent *)event
                         source:(id<NSDraggingSource>)source;
@end

static char NSViewDraggingTypesKey;
static char NSViewSpringLoadingEnabledKey;
static char NSViewSpringLoadingHighlightKey;
static char NSViewActiveDraggingTargetKey;
static char NSViewActiveDraggingOperationKey;

static BOOL NSViewAcceptsDraggingInfo(NSView *view, id<NSDraggingInfo> info)
{
    NSArray *registered = view.registeredDraggedTypes;
    NSArray *offered = info.draggingPasteboard.types;
    for (id type in registered)
        if ([offered containsObject:type])
            return YES;
    return NO;
}

static NSMutableSet *NSViewDraggingTypes(NSView *view)
{
    NSMutableSet *types = objc_getAssociatedObject(view, &NSViewDraggingTypesKey);
    if (types == nil) {
        types = [[NSMutableSet alloc] init];
        objc_setAssociatedObject(view, &NSViewDraggingTypesKey, types,
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return types;
}

@implementation NSView (NSDragging)

- (void)registerForDraggedTypes:(NSArray *)newTypes
{
    NSMutableSet *types = NSViewDraggingTypes(self);
    @synchronized (types) {
        for (id type in newTypes)
            if ([type isKindOfClass:[NSString class]])
                [types addObject:type];
    }
}

- (void)unregisterDraggedTypes
{
    NSMutableSet *types = NSViewDraggingTypes(self);
    @synchronized (types) {
        [types removeAllObjects];
    }
}

- (NSArray *)registeredDraggedTypes
{
    NSMutableSet *types = NSViewDraggingTypes(self);
    @synchronized (types) {
        return [[types allObjects] copy];
    }
}

- (NSDraggingSession *)beginDraggingSessionWithItems:(NSArray *)items
                                               event:(NSEvent *)event
                                              source:(id<NSDraggingSource>)source
{
    NSDraggingSession *session = [[NSDraggingSession alloc]
        _initWithItems:items event:event source:source];
    return session;
}

- (NSDragOperation)draggingEntered:(id<NSDraggingInfo>)sender
{
    (void)sender;
    return NSDragOperationNone;
}

- (NSDragOperation)draggingUpdated:(id<NSDraggingInfo>)sender
{
    (void)sender;
    return NSDragOperationNone;
}

- (void)draggingExited:(id<NSDraggingInfo>)sender
{
    (void)sender;
}

- (BOOL)prepareForDragOperation:(id<NSDraggingInfo>)sender
{
    (void)sender;
    return NO;
}

- (BOOL)performDragOperation:(id<NSDraggingInfo>)sender
{
    (void)sender;
    return NO;
}

- (void)concludeDragOperation:(id<NSDraggingInfo>)sender
{
    (void)sender;
}

- (void)draggingEnded:(id<NSDraggingInfo>)sender
{
    (void)sender;
}

- (BOOL)wantsPeriodicDraggingUpdates
{
    return NO;
}

- (void)updateDraggingItemsForDrag:(id<NSDraggingInfo>)sender
{
    (void)sender;
}

- (void)setSpringLoadingEnabled:(BOOL)enabled
{
    objc_setAssociatedObject(self, &NSViewSpringLoadingEnabledKey, @(enabled),
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (BOOL)isSpringLoadingEnabled
{
    return [objc_getAssociatedObject(self, &NSViewSpringLoadingEnabledKey)
        boolValue];
}

- (BOOL)springLoadingHighlight
{
    return [objc_getAssociatedObject(self, &NSViewSpringLoadingHighlightKey)
        boolValue];
}

- (void)setSpringLoadingHighlight:(BOOL)highlight
{
    objc_setAssociatedObject(self, &NSViewSpringLoadingHighlightKey, @(highlight),
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

/* Internal routing hook. The hit-tested deepest view may decline; callers can
 * walk superviews and use registeredDraggedTypes to select a destination. */
- (NSView *)_draggingDestinationAtPoint:(NSPoint)point
{
    NSView *candidate = [self hitTest:point];
    for (NSView *view = candidate; view != nil; view = view.superview) {
        if (view.registeredDraggedTypes.count != 0)
            return view;
    }
    return nil;
}

- (NSDragOperation)_updateDraggingDestinationAtPoint:(NSPoint)point
                                                 info:(id<NSDraggingInfo>)info
{
    // TODO: Connect this router to the window event transport's drag events.
    NSView *target = [self hitTest:point];
    while (target != nil && !NSViewAcceptsDraggingInfo(target, info))
        target = target.superview;
    NSView *previous = objc_getAssociatedObject(self, &NSViewActiveDraggingTargetKey);
    if (previous != target) {
        if (previous != nil)
            [previous draggingExited:info];
        objc_setAssociatedObject(self, &NSViewActiveDraggingTargetKey, target,
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (target == nil) {
            objc_setAssociatedObject(self, &NSViewActiveDraggingOperationKey, @0,
                OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            return NSDragOperationNone;
        }
        NSDragOperation operation = [target draggingEntered:info] &
            info.draggingSourceOperationMask;
        objc_setAssociatedObject(self, &NSViewActiveDraggingOperationKey, @(operation),
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return operation;
    }
    if (target == nil)
        return NSDragOperationNone;
    NSDragOperation operation = [target draggingUpdated:info] &
        info.draggingSourceOperationMask;
    objc_setAssociatedObject(self, &NSViewActiveDraggingOperationKey, @(operation),
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return operation;
}

- (BOOL)_prepareAndPerformDropWithInfo:(id<NSDraggingInfo>)info
{
    NSView *target = objc_getAssociatedObject(self, &NSViewActiveDraggingTargetKey);
    NSDragOperation operation = [objc_getAssociatedObject(self,
        &NSViewActiveDraggingOperationKey) unsignedLongLongValue];
    if (target == nil || operation == NSDragOperationNone ||
        ![target prepareForDragOperation:info])
        return NO;
    BOOL performed = [target performDragOperation:info];
    if (performed)
        [target concludeDragOperation:info];
    [target draggingEnded:info];
    objc_setAssociatedObject(self, &NSViewActiveDraggingTargetKey, nil,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &NSViewActiveDraggingOperationKey, @0,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return performed;
}

@end
