// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@class NSEvent;
@class NSKeyValueDependencyInfo;
@class NSPointerArray;

@interface NSResponder : NSObject {
@private
    // Tahoe's first responder field is followed by dependency and reverse-link
    // pointers. They are reserved until those relationship behaviors are ported.
    __weak id _nextResponder;
    NSKeyValueDependencyInfo *_dependencyInfo;
    NSPointerArray *_respondersWeAreNextFor;
}
@property (nonatomic, weak) NSResponder *nextResponder;
- (BOOL)acceptsFirstResponder;
- (BOOL)becomeFirstResponder;
- (BOOL)resignFirstResponder;
- (BOOL)tryToPerform:(SEL)action with:(id)sender;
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
- (void)scrollWheel:(NSEvent *)event;
- (void)noResponderFor:(SEL)selector;
@end
