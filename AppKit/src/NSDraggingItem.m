// SPDX-License-Identifier: MIT
#import <AppKit/NSDraggingItem.h>
#import <AppKit/NSPasteboard.h>
#import <AppKit/NSView.h>
#import <AppKit/NSImage.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSValue.h>
#include <math.h>
#include <objc/runtime.h>

static char NSDraggingItemPasteboardKey;
static char NSDraggingItemPasteboardSnapshotKey;
static char NSDraggingItemSessionSnapshotKey;

@implementation NSDraggingItem

- (void)dealloc
{
    // Match Tahoe's explicit ownership teardown for the pasteboard payload,
    // local object, resolved image components, and copied provider block.
    _item = nil;
    _localObject = nil;
    _components = nil;
    _componentsProvider = nil;
    objc_setAssociatedObject(self, &NSDraggingItemPasteboardKey, nil,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &NSDraggingItemPasteboardSnapshotKey, nil,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &NSDraggingItemSessionSnapshotKey, nil,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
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
        // Keep a stable copy of the pasteboard item's transport-visible data.
        // The original writer remains `_item`; this snapshot is deliberately
        // separate so later pasteboard mutations do not silently change it.
        if (pasteboard != nil) {
            NSArray *types = [pasteboard respondsToSelector:@selector(types)]
                ? [pasteboard types] : nil;
            NSMutableDictionary *snapshot = [NSMutableDictionary dictionary];
            for (id type in types) {
                id value = nil;
                if ([pasteboard respondsToSelector:@selector(dataForType:)])
                    value = [pasteboard dataForType:type];
                if (value == nil &&
                    [pasteboard respondsToSelector:@selector(propertyListForType:)])
                    value = [pasteboard propertyListForType:type];
                if (value == nil &&
                    [pasteboard respondsToSelector:@selector(stringForType:)])
                    value = [pasteboard stringForType:type];
                if (value != nil)
                    snapshot[type] = value;
            }
            objc_setAssociatedObject(self, &NSDraggingItemPasteboardSnapshotKey,
                [snapshot copy], OBJC_ASSOCIATION_COPY_NONATOMIC);
        } else {
            objc_setAssociatedObject(self, &NSDraggingItemPasteboardSnapshotKey,
                nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }
}

- (NSDictionary *)draggingPasteboardSnapshot
{
    @synchronized (self) {
        NSDictionary *snapshot = objc_getAssociatedObject(
            self, &NSDraggingItemPasteboardSnapshotKey);
        return snapshot ?: [NSDictionary dictionary];
    }
}

- (NSDictionary *)_snapshotForDraggingSession
{
    @synchronized (self) {
        NSDictionary *snapshot = objc_getAssociatedObject(
            self, &NSDraggingItemSessionSnapshotKey);
        if (snapshot != nil)
            return snapshot;
        NSDictionary *pasteboard = [self draggingPasteboardSnapshot];
        NSArray *components = [[self imageComponents] copy];
        snapshot = @{
            @"item": _item ?: [NSNull null],
            @"localObject": _localObject ?: [NSNull null],
            @"frame": [NSValue valueWithRect:_frame],
            @"pasteboard": pasteboard,
            @"imageComponents": components
        };
        objc_setAssociatedObject(self, &NSDraggingItemSessionSnapshotKey,
                                 snapshot, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return snapshot;
    }
}

- (void)_endDraggingSession
{
    @synchronized (self) {
        objc_setAssociatedObject(self, &NSDraggingItemSessionSnapshotKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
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
        if (components != nil)
            return components;
        if (_componentsProvider == nil)
            return @[];
    }

    // Providers are client code: invoke outside the item lock so they can
    // safely query or update this item without deadlocking.
    NSArray<NSDraggingImageComponent *> *(^provider)(void);
    @synchronized (self) {
        components = _components;
        provider = _componentsProvider;
    }
    if (components != nil)
        return components;
    if (provider == nil)
        return @[];
    NSArray<NSDraggingImageComponent *> *resolved = [provider() copy] ?: @[];
    @synchronized (self) {
        if (_components == nil)
            _components = resolved;
        components = _components;
    }
    return components;
}
- (void)setImageComponents:(NSArray<NSDraggingImageComponent *> *)components
{
    NSArray<NSDraggingImageComponent *> *snapshot = [components copy];
    // nil means unresolved: preserve lazy-provider semantics. An explicitly
    // empty array, in contrast, is a resolved result with no image components.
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
        _components = nil;
    }
}

- (void)setDraggingFrame:(NSRect)frame contents:(id)contents
{
    [self setDraggingFrame:frame];
    frame = self.draggingFrame;
    if ([contents respondsToSelector:@selector(bounds)]) {
        NSRect bounds = [contents bounds];
        if (isfinite(bounds.size.width) && isfinite(bounds.size.height) &&
            bounds.size.width >= 0.0 && bounds.size.height >= 0.0) {
            frame.size = bounds.size;
            [self setDraggingFrame:frame];
            frame = self.draggingFrame;
        }
    } else if ([contents respondsToSelector:@selector(size)]) {
        NSSize size = [contents size];
        if (isfinite(size.width) && isfinite(size.height) &&
            size.width >= 0.0 && size.height >= 0.0) {
            frame.size = size;
            [self setDraggingFrame:frame];
            frame = self.draggingFrame;
        }
    }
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

@end
