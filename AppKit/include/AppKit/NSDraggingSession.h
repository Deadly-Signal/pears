// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSGeometry.h>

@class NSPasteboard;
@protocol NSDraggingSource;

@interface NSDraggingSession : NSObject {
@private
    void *_private;
    NSPoint _offset;
    id <NSDraggingSource> _source;
    id _alternateDragSource;
    id _localContext;
    NSArray *_localItemObjects;
    id _filePromiseDragSource;
    NSPasteboard *_pboard;
    id _compositeImageCache;
    signed char _animatesOnCancelOrFail;
    NSPoint _startLocation;
}
@property (readonly) id <NSDraggingSource> source;
@property (retain) id localContext;
@property NSPoint startLocation;
@property NSPoint draggingLocation;
@property NSPoint draggingImageOffset;
@property (copy) NSArray *localItemObjects;
@property long long draggingFormation;
@property signed char animatesToStartingPositionsOnCancelOrFail;
@property (readonly) NSPasteboard *draggingPasteboard;
@property (readonly) long long draggingSequenceNumber;
/* Local coordinator hooks; Tahoe's public session surface does not expose a
 * synchronous event-loop completion method. */
- (void)_endDraggingSessionWithOperation:(long long)operation;
- (void)_cancelDraggingSession;
@end
