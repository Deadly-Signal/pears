// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>

@class NSEvent;
@class NSKeyValueDependencyInfo;
@class NSPointerArray;
@class NSUndoManager;

@interface NSResponder : NSObject {
@private
    // Tahoe's first responder field is followed by dependency and reverse-link
    // pointers. They are reserved until those relationship behaviors are ported.
    __weak id _nextResponder;
    NSKeyValueDependencyInfo *_dependencyInfo;
    NSPointerArray *_respondersWeAreNextFor;
}
@property (nonatomic, weak) NSResponder *nextResponder;
// A reassignment that would make the successor chain lead back to this
// responder is ignored, preserving the existing chain.
- (BOOL)acceptsFirstResponder;
- (BOOL)becomeFirstResponder;
- (BOOL)resignFirstResponder;
- (BOOL)tryToPerform:(SEL)action with:(id)sender;
- (id)supplementalTargetForAction:(SEL)action sender:(id)sender;
- (id)targetForAction:(SEL)action to:(id)target from:(id)sender;
- (BOOL)performKeyEquivalent:(NSEvent *)event;
- (void)doCommandBySelector:(SEL)selector;
- (void)insertText:(id)text;
- (void)interpretKeyEvents:(NSArray *)events;
- (BOOL)_shouldPostEventNotifications;
- (void)_setShouldPostEventNotifications:(BOOL)enabled;
- (void)_postEventNotification:(id)notification;
- (BOOL)_wantsTouchesForEvent:(NSEvent *)event;
- (BOOL)_wantsKeyDownForEvent:(NSEvent *)event;
- (BOOL)wantsForwardedScrollEvents;
- (BOOL)wantsForwardedScrollEventsForAxis:(NSInteger)axis;
- (BOOL)wantsScrollEventsForSwipeTrackingOnAxis:(NSInteger)axis;
- (NSResponder *)_firstResponderForEvent:(NSEvent *)event;
- (NSResponder *)_nextResponderForEvent:(NSEvent *)event;
- (void)_touchesBeganWithEvent:(NSEvent *)event;
- (void)_touchesMovedWithEvent:(NSEvent *)event;
- (void)_touchesEndedWithEvent:(NSEvent *)event;
- (void)_touchesCancelledWithEvent:(NSEvent *)event;
- (NSUndoManager *)undoManager;
- (void)undo:(id)sender;
- (void)redo:(id)sender;
- (void)keyDown:(NSEvent *)event;
- (void)keyUp:(NSEvent *)event;
- (void)flagsChanged:(NSEvent *)event;
- (void)mouseDown:(NSEvent *)event;
- (void)mouseUp:(NSEvent *)event;
- (void)mouseMoved:(NSEvent *)event;
- (void)mouseDragged:(NSEvent *)event;
- (void)rightMouseDown:(NSEvent *)event;
- (void)rightMouseUp:(NSEvent *)event;
- (void)rightMouseDragged:(NSEvent *)event;
- (void)otherMouseDown:(NSEvent *)event;
- (void)otherMouseUp:(NSEvent *)event;
- (void)otherMouseDragged:(NSEvent *)event;
- (void)mouseCancelled:(NSEvent *)event;
- (void)contextMenuKeyDown:(NSEvent *)event;
- (void)pressureChangeWithEvent:(NSEvent *)event;
- (void)scrollWheel:(NSEvent *)event;
- (void)touchesBeganWithEvent:(NSEvent *)event;
- (void)touchesMovedWithEvent:(NSEvent *)event;
- (void)touchesEndedWithEvent:(NSEvent *)event;
- (void)touchesCancelledWithEvent:(NSEvent *)event;
- (void)magnifyWithEvent:(NSEvent *)event;
- (void)rotateWithEvent:(NSEvent *)event;
- (void)swipeWithEvent:(NSEvent *)event;
- (void)beginGestureWithEvent:(NSEvent *)event;
- (void)endGestureWithEvent:(NSEvent *)event;
- (void)smartMagnifyWithEvent:(NSEvent *)event;
- (void)noResponderFor:(SEL)selector;
@end
