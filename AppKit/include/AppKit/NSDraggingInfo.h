// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSDragging.h>

@interface NSDraggingInfo : NSObject <NSDraggingInfo>
- (instancetype)initWithPasteboard:(NSPasteboard *)pasteboard
                            source:(id)source
                        sourceMask:(NSDragOperation)sourceMask
                          location:(NSPoint)location
                     sequenceNumber:(NSInteger)sequenceNumber;
@property (readonly) NSPoint draggingLocation;
@property (readonly) NSWindow *draggingDestinationWindow;
@property (readonly) id draggingSource;
@property (readonly) NSDragOperation draggingSourceOperationMask;
@property (readonly) NSPasteboard *draggingPasteboard;
@property (readonly) NSDraggingFormation draggingFormation;
@property (readonly) NSInteger draggingSequenceNumber;
@property (readonly) BOOL animatesToDestination;
@property (readonly) NSInteger numberOfValidItemsForDrop;
@property (readonly) BOOL springLoadingHighlight;
@property (readonly) id localContext;
@property (readonly, copy) NSArray *localItems;
- (NSPoint)draggingLocationInWindow:(NSWindow *)window;
- (NSPoint)draggingLocationOnScreen;
- (void)resetSpringLoading;
@end
