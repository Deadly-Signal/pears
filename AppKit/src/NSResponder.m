// SPDX-License-Identifier: MIT
#import <AppKit/NSResponder.h>

@implementation NSResponder

// Private test marker: a missing selector exposes duplicate-class selection.
- (BOOL)pearsStandaloneResponder { return YES; }

- (BOOL)acceptsFirstResponder { return NO; }
- (BOOL)becomeFirstResponder { return YES; }
- (BOOL)resignFirstResponder { return YES; }

// Read through the accessor so subclasses can provide a dynamic successor.
#define FORWARD_EVENT(method) \
    - (void)method:(NSEvent *)event \
    { \
        NSResponder *next = self.nextResponder; \
        if (next != nil) \
            [next method:event]; \
        else \
            [self noResponderFor:_cmd]; \
    }

FORWARD_EVENT(keyDown)
FORWARD_EVENT(keyUp)
FORWARD_EVENT(flagsChanged)
FORWARD_EVENT(mouseDown)
FORWARD_EVENT(mouseUp)
FORWARD_EVENT(mouseMoved)
FORWARD_EVENT(mouseDragged)
FORWARD_EVENT(rightMouseDown)
FORWARD_EVENT(rightMouseUp)
FORWARD_EVENT(rightMouseDragged)
FORWARD_EVENT(otherMouseDown)
FORWARD_EVENT(otherMouseUp)
FORWARD_EVENT(otherMouseDragged)
FORWARD_EVENT(scrollWheel)
#undef FORWARD_EVENT

- (void)noResponderFor:(SEL)selector
{
    // The standalone slice has no audio backend for the unhandled key beep.
    (void)selector;
}

@end
