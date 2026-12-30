// SPDX-License-Identifier: MIT
#import <AppKit/NSDraggingItem.h>
#include <math.h>
#include <objc/runtime.h>

static char NSDraggingItemPasteboardKey;

@implementation NSDraggingItem

- (void)dealloc
{
    // Match Tahoe's explicit ownership teardown for the pasteboard payload,
    // local object, resolved image components, and copied provider block.
    _item = nil;
    _localObject = nil;
    _components = nil;
    _componentsProvider = nil;
}

- (instancetype)initWithPasteboardWriter:(id)writer
{
    self = [super init];
    if (self != nil)
        _item = writer;
    return self;
}

- (instancetype)_initWithPasteboardItem:(id)item localItem:(id)localItem
{
    self = [super init];
    if (self != nil) {
        _item = item;
        _localObject = localItem;
    }
    return self;
}

- (instancetype)initWithPasteboardWriter:(id)writer
                                   frame:(NSRect)frame
                                contents:(id)contents
{
    self = [self initWithPasteboardWriter:writer];
    if (self != nil)
        [self setDraggingFrame:frame contents:contents];
    return self;
}

- (id)item { return _item; }
- (id)draggingPasteboard
{
    @synchronized (self) {
        return objc_getAssociatedObject(self, &NSDraggingItemPasteboardKey);
    }
}

- (void)setDraggingPasteboard:(id)pasteboard
{
    @synchronized (self) {
        objc_setAssociatedObject(self, &NSDraggingItemPasteboardKey,
            pasteboard, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

- (id)localObject { return _localObject; }
- (void)setLocalObject:(id)object { _localObject = object; }
- (NSRect)draggingFrame
{
    NSRect frame;
    @synchronized (self) {
        frame = _frame;
    }
    return frame;
}
- (void)setDraggingFrame:(NSRect)frame
{
    // Tahoe clamps invalid negative extents. Its default path also normalizes
    // NaN via the platform max operation; keep finite origins independent.
    if (frame.size.width < 0.0)
        frame.size.width = 0.0;
    if (frame.size.height < 0.0)
        frame.size.height = 0.0;
    if (isnan(frame.size.width))
        frame.size.width = 0.0;
    if (isnan(frame.size.height))
        frame.size.height = 0.0;
    @synchronized (self) {
        _frame = frame;
    }
}
- (NSArray<NSDraggingImageComponent *> *)imageComponents
{
    NSArray<NSDraggingImageComponent *> *components;
    @synchronized (self) {
        components = _components;
        if (components == nil && _componentsProvider != nil) {
            NSArray<NSDraggingImageComponent *> *(^provider)(void) =
                (NSArray<NSDraggingImageComponent *> *(^)(void))_componentsProvider;
            components = [provider() copy];
            if (components == nil)
                components = @[];
            _components = components;
        }
        if (components == nil)
            components = @[];
    }
    return components;
}
- (void)setImageComponents:(NSArray<NSDraggingImageComponent *> *)components
{
    NSArray<NSDraggingImageComponent *> *snapshot = [components copy];
    @synchronized (self) {
        _components = snapshot;
    }
}
- (NSArray<NSDraggingImageComponent *> *(^)(void))imageComponentsProvider
{
    NSArray<NSDraggingImageComponent *> *(^provider)(void);
    @synchronized (self) {
        provider = _componentsProvider;
    }
    return provider;
}
- (void)setImageComponentsProvider:
    (NSArray<NSDraggingImageComponent *> *(^)(void))provider
{
    NSArray<NSDraggingImageComponent *> *(^snapshot)(void) = [provider copy];
    @synchronized (self) {
        _componentsProvider = snapshot;
    }
}

- (void)setDraggingFrame:(NSRect)frame contents:(id)contents
{
    [self setDraggingFrame:frame];
    frame = self.draggingFrame;
    // Tahoe defers creation until imageComponents is requested; capturing the
    // normalized frame here keeps later frame-only changes from moving it.
    self.imageComponentsProvider = ^NSArray<NSDraggingImageComponent *> *{
        NSDraggingImageComponent *component =
            [NSDraggingImageComponent draggingImageComponentWithKey:@"contents"];
        component.contents = contents;
        component.frame = frame;
        return @[component];
    };
    self.imageComponents = nil;
}

- (NSString *)description
{
    return [NSString stringWithFormat:@"<NSDraggingItem item=%@ frame=%@>",
        _item, NSStringFromRect(_frame)];
}

// TODO: Connect this pasteboard state to drag-session transport and snapshots.
// TODO: Render image components through the live dragging-image pipeline.
@end
