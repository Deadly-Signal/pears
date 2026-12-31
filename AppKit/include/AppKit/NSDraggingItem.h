// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSDraggingImageComponent.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>

@interface NSDraggingItem : NSObject {
@private
    id _item;
    id _localObject;
    NSRect _frame;
    NSArray<NSDraggingImageComponent *> *_components;
    id _componentsProvider;
}

- (instancetype)initWithPasteboardWriter:(id)writer;
- (instancetype)_initWithPasteboardItem:(id)item localItem:(id)localItem;
- (instancetype)initWithPasteboardWriter:(id)writer
                                   frame:(NSRect)frame
                                contents:(id)contents;
@property (nonatomic, copy) NSArray<NSDraggingImageComponent *> *imageComponents;
@property (nonatomic, retain) id localObject;
@property (nonatomic, readonly) id item;
@property (nonatomic, retain) id draggingPasteboard;
// Immutable type-to-payload snapshot captured when draggingPasteboard is set.
@property (nonatomic, readonly, copy) NSDictionary *draggingPasteboardSnapshot;
@property (nonatomic) NSRect draggingFrame;
@property (nonatomic, copy) NSArray<NSDraggingImageComponent *> *(^imageComponentsProvider)(void);
- (void)setDraggingFrame:(NSRect)frame contents:(id)contents;
/* Stable per-session payload used by drag transport/render adapters. */
- (NSDictionary *)_snapshotForDraggingSession;
- (void)_endDraggingSession;
@end
