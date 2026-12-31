// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSGeometry.h>
#import <AppKit/NSView.h>

@class NSEvent;
@class NSString;
@class NSPasteboard;
@class NSDraggingItem;
@class NSWindow;

@protocol NSPasteboardWriting <NSObject>
@optional
- (NSArray *)writableTypesForPasteboard:(NSPasteboard *)pasteboard;
- (id)pasteboardPropertyListForType:(NSString *)type;
- (BOOL)writeToPasteboard:(NSPasteboard *)pasteboard;
@end

@protocol NSPasteboardReading <NSObject>
@optional
+ (NSArray *)readableTypesForPasteboard:(NSPasteboard *)pasteboard;
- (instancetype)initWithPasteboardPropertyList:(id)propertyList
                                         ofType:(NSString *)type;
@end

typedef unsigned long long NSDragOperation;
enum {
    NSDragOperationNone = 0,
    NSDragOperationCopy = 1,
    NSDragOperationLink = 2,
    NSDragOperationGeneric = 4,
    NSDragOperationPrivate = 8,
    NSDragOperationMove = 16,
    NSDragOperationDelete = 32,
    NSDragOperationEvery = ~0ULL
};

typedef enum {
    NSDraggingContextOutsideApplication = 0,
    NSDraggingContextWithinApplication = 1
} NSDraggingContext;

typedef enum {
    NSDraggingFormationDefault = 0,
    NSDraggingFormationNone = 1,
    NSDraggingFormationPile = 2,
    NSDraggingFormationList = 3,
    NSDraggingFormationGrid = 4
} NSDraggingFormation;

typedef enum {
    NSDraggingItemEnumerationConcurrent = 1UL << 0,
    NSDraggingItemEnumerationClearNonenumeratedImages = 1UL << 1
} NSDraggingItemEnumerationOptions;

@protocol NSDraggingInfo <NSObject>
@property (readonly) NSPasteboard *draggingPasteboard;
@property (readonly) NSPoint draggingLocation;
@property (readonly) NSWindow *draggingDestinationWindow;
@property (readonly) id draggingSource;
@property (readonly) NSDragOperation draggingSourceOperationMask;
@property (readonly) NSDraggingFormation draggingFormation;
@property (readonly) NSInteger draggingSequenceNumber;
@property (readonly) BOOL animatesToDestination;
@property (readonly) NSInteger numberOfValidItemsForDrop;
@property (readonly) BOOL springLoadingHighlight;
- (void)enumerateDraggingItemsWithOptions:(NSDraggingItemEnumerationOptions)options
                                  forView:(NSView *)view
                                  classes:(NSArray *)classes
                            searchOptions:(NSDictionary *)searchOptions
                               usingBlock:(void (^)(NSDraggingItem *, NSInteger,
                                                    BOOL *))block;
- (void)resetSpringLoading;
@end

@protocol NSDraggingSource <NSObject>
@optional
- (NSDragOperation)draggingSession:(id)session
    sourceOperationMaskForDraggingContext:(NSDraggingContext)context;
- (NSDragOperation)draggingSession:(id)session
    sourceOperationMaskForDraggingContext:(NSDraggingContext)context
                    includingModifiers:(BOOL)modifiers;
- (BOOL)ignoreModifierKeysForDraggingSession:(id)session;
- (void)draggingSession:(id)session willBeginAtPoint:(NSPoint)screenPoint;
- (void)draggingSession:(id)session movedToPoint:(NSPoint)screenPoint;
- (void)draggingSession:(id)session endedAtPoint:(NSPoint)screenPoint
              operation:(NSDragOperation)operation;
- (void)draggingSession:(id)session
         willEndAtPoint:(NSPoint)screenPoint
              operation:(NSDragOperation)operation;
@end

@protocol NSDraggingDestination <NSObject>
@optional
- (NSDragOperation)draggingEntered:(id<NSDraggingInfo>)sender;
- (NSDragOperation)draggingUpdated:(id<NSDraggingInfo>)sender;
- (void)draggingExited:(id<NSDraggingInfo>)sender;
- (BOOL)prepareForDragOperation:(id<NSDraggingInfo>)sender;
- (BOOL)performDragOperation:(id<NSDraggingInfo>)sender;
- (void)concludeDragOperation:(id<NSDraggingInfo>)sender;
- (void)draggingEnded:(id<NSDraggingInfo>)sender;
- (BOOL)wantsPeriodicDraggingUpdates;
- (void)updateDraggingItemsForDrag:(id<NSDraggingInfo>)sender;
@end

@interface NSView (NSDragging)
- (void)registerForDraggedTypes:(NSArray *)newTypes;
- (void)unregisterDraggedTypes;
- (NSArray *)registeredDraggedTypes;
- (id)beginDraggingSessionWithItems:(NSArray *)items event:(NSEvent *)event
                             source:(id<NSDraggingSource>)source;
- (NSDragOperation)draggingEntered:(id<NSDraggingInfo>)sender;
- (NSDragOperation)draggingUpdated:(id<NSDraggingInfo>)sender;
- (void)draggingExited:(id<NSDraggingInfo>)sender;
- (BOOL)prepareForDragOperation:(id<NSDraggingInfo>)sender;
- (BOOL)performDragOperation:(id<NSDraggingInfo>)sender;
- (void)concludeDragOperation:(id<NSDraggingInfo>)sender;
- (void)draggingEnded:(id<NSDraggingInfo>)sender;
- (BOOL)wantsPeriodicDraggingUpdates;
- (void)updateDraggingItemsForDrag:(id<NSDraggingInfo>)sender;
- (BOOL)isSpringLoadingEnabled;
- (void)setSpringLoadingEnabled:(BOOL)enabled;
- (BOOL)springLoadingHighlight;
- (void)setSpringLoadingHighlight:(BOOL)highlight;
@end

