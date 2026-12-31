// SPDX-License-Identifier: MIT
#import <AppKit/NSResponder.h>
#import <Foundation/NSPointerArray.h>
#import <Foundation/NSUndoManager.h>
#import <Foundation/NSMutableSet.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSArray.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSSound.h>
#import <AppKit/NSKeyBindingManager.h>
#import <objc/runtime.h>

#include <dlfcn.h>

@implementation NSResponder

static char PearsResponderPostsEventNotificationsKey;

static BOOL PearsResponderForwardEvent(NSResponder *responder, SEL selector,
                                       NSEvent *event)
{
    NSMutableSet *visited = [NSMutableSet set];
    [visited addObject:responder];
    NSResponder *candidate = responder.nextResponder;
    while (candidate != nil && ![visited containsObject:candidate]) {
        [visited addObject:candidate];
        if ([candidate respondsToSelector:selector]) {
            IMP implementation = [candidate methodForSelector:selector];
            if (implementation != NULL) {
                ((void (*)(id, SEL, id))implementation)(candidate, selector, event);
                return YES;
            }
        }
        candidate = candidate.nextResponder;
    }
    [responder noResponderFor:selector];
    return NO;
}

- (BOOL)_shouldPostEventNotifications
{
    return objc_getAssociatedObject(self,
        &PearsResponderPostsEventNotificationsKey) != nil;
}

- (void)_setShouldPostEventNotifications:(BOOL)enabled
{
    objc_setAssociatedObject(self, &PearsResponderPostsEventNotificationsKey,
        enabled ? self : nil, OBJC_ASSOCIATION_ASSIGN);
}

- (void)_postEventNotification:(id)notification
{
    if (notification == nil || !self._shouldPostEventNotifications)
        return;
    [[NSNotificationCenter defaultCenter] postNotification:notification];
}

- (BOOL)_wantsTouchesForEvent:(NSEvent *)event
{
    (void)event;
    return NO;
}

- (BOOL)_wantsKeyDownForEvent:(NSEvent *)event
{
    (void)event;
    return NO;
}

- (BOOL)wantsForwardedScrollEvents
{
    return NO;
}

- (BOOL)wantsForwardedScrollEventsForAxis:(NSInteger)axis
{
    (void)axis;
    return [self wantsForwardedScrollEvents];
}

- (BOOL)wantsScrollEventsForSwipeTrackingOnAxis:(NSInteger)axis
{
    (void)axis;
    return NO;
}

- (NSResponder *)_firstResponderForEvent:(NSEvent *)event
{
    (void)event;
    return nil;
}

- (NSResponder *)_nextResponderForEvent:(NSEvent *)event
{
    (void)event;
    return self.nextResponder;
}

// The reverse list is deliberately weak: responder chains must not extend the
// lifetime of either endpoint. Keep the Tahoe ivars in the header unchanged.
- (void)setNextResponder:(NSResponder *)responder
{
    if (_nextResponder == responder)
        return;

    // A successor that already leads back to us would make every chain walk
    // cyclic. Reject the assignment before changing either weak-link list.
    NSMutableSet *visited = [NSMutableSet set];
    NSResponder *candidate = responder;
    while (candidate != nil && ![visited containsObject:candidate]) {
        if (candidate == self)
            return;
        [visited addObject:candidate];
        candidate = candidate.nextResponder;
    }

    NSResponder *oldResponder = _nextResponder;
    if (oldResponder != nil) {
        NSPointerArray *oldBackReferences = oldResponder->_respondersWeAreNextFor;
        for (NSUInteger index = oldBackReferences.count; index > 0; index--) {
            if ([oldBackReferences pointerAtIndex:index - 1] == (__bridge void *)self)
                [oldBackReferences removePointerAtIndex:index - 1];
        }
        [oldBackReferences compact];
        if (oldBackReferences.count == 0)
            oldResponder->_respondersWeAreNextFor = nil;
    }

    _nextResponder = responder;
    if (responder != nil) {
        if (responder->_respondersWeAreNextFor == nil)
            responder->_respondersWeAreNextFor =
                [NSPointerArray weakObjectsPointerArray];
        [responder->_respondersWeAreNextFor addPointer:(__bridge void *)self];
    }
}

- (void)dealloc
{
    NSPointerArray *dependents = _respondersWeAreNextFor;
    for (NSUInteger index = dependents.count; index > 0; index--) {
        NSResponder *dependent =
            (__bridge NSResponder *)[dependents pointerAtIndex:index - 1];
        if (dependent != nil && dependent->_nextResponder == self)
            dependent->_nextResponder = nil;
    }
}

// Private test marker: a missing selector exposes duplicate-class selection.
- (BOOL)pearsStandaloneResponder { return YES; }

- (BOOL)acceptsFirstResponder { return NO; }
- (BOOL)becomeFirstResponder { return YES; }
- (BOOL)resignFirstResponder { return YES; }

// Tahoe's base responder declines key equivalents; windows and controls decide
// which responder receives this query rather than forwarding it as an event.
- (BOOL)performKeyEquivalent:(NSEvent *)event
{
    (void)event;
    return NO;
}

// Search this responder and then its dynamic nextResponder chain. The visited
// set makes malformed cycles finite while preserving first-match dispatch.
- (BOOL)tryToPerform:(SEL)action with:(id)sender
{
    if (action == NULL)
        return NO;

    NSMutableSet *visited = [NSMutableSet set];
    NSResponder *responder = self;
    while (responder != nil && ![visited containsObject:responder]) {
        [visited addObject:responder];
        if ([responder respondsToSelector:action]) {
            IMP implementation = [responder methodForSelector:action];
            if (implementation != NULL) {
                ((void (*)(id, SEL, id))implementation)(responder, action, sender);
                return YES;
            }
        }
        responder = responder.nextResponder;
    }
    return NO;
}

- (id)targetForAction:(SEL)action to:(id)target from:(id)sender
{
    if (action == NULL)
        return nil;
    if (target != nil)
        return [target respondsToSelector:action] ? target : nil;

    NSMutableSet *visited = [NSMutableSet set];
    NSResponder *responder = self;
    while (responder != nil && ![visited containsObject:responder]) {
        [visited addObject:responder];
        if ([responder respondsToSelector:action])
            return responder;
        id supplemental = [responder supplementalTargetForAction:action sender:sender];
        if (supplemental != nil && [supplemental respondsToSelector:action])
            return supplemental;
        responder = responder.nextResponder;
    }
    return nil;
}

// Tahoe's NSResponder implementation returns nil here. Subclasses may override
// this hook to supply an action target without changing the responder chain.
- (id)supplementalTargetForAction:(SEL)action sender:(id)sender
{
    (void)action;
    (void)sender;
    return nil;
}

- (NSUndoManager *)undoManager
{
    NSMutableSet *visited = [NSMutableSet set];
    NSResponder *responder = self;
    IMP baseImplementation = class_getMethodImplementation([NSResponder class],
                                                            @selector(undoManager));
    while (responder != nil && ![visited containsObject:responder]) {
        [visited addObject:responder];
        NSResponder *next = responder.nextResponder;
        if (next == nil)
            return nil;
        // Ask an override so subclasses that own an undo manager retain their
        // normal semantics; follow the base implementation iteratively.
        IMP implementation = [next methodForSelector:@selector(undoManager)];
        if (implementation != baseImplementation) {
            NSUndoManager *manager =
                ((id (*)(id, SEL))implementation)(next, @selector(undoManager));
            if (manager != nil)
                return manager;
        }
        responder = next;
    }
    return nil;
}

- (void)undo:(id)sender
{
    (void)sender;
    [[self undoManager] undo];
}

- (void)redo:(id)sender
{
    (void)sender;
    [[self undoManager] redo];
}

- (void)doCommandBySelector:(SEL)selector
{
    if (selector == NULL)
        return;
    (void)[self tryToPerform:selector with:nil];
}

- (void)insertText:(id)text
{
    NSMutableSet *visited = [NSMutableSet set];
    [visited addObject:self];
    NSResponder *responder = self.nextResponder;
    SEL selector = @selector(insertText:);
    while (responder != nil && ![visited containsObject:responder]) {
        [visited addObject:responder];
        IMP implementation = [responder methodForSelector:selector];
        IMP baseImplementation =
            class_getMethodImplementation([NSResponder class], selector);
        if (implementation != NULL && implementation != baseImplementation) {
            ((void (*)(id, SEL, id))implementation)(responder, selector, text);
            return;
        }
        responder = responder.nextResponder;
    }
}

- (void)interpretKeyEvents:(NSArray *)events
{
    if (events == nil || events.count == 0)
        return;
    [NSKeyBindingManager interpretKeyEvents:events sender:self];
}

- (void)_touchesBeganWithEvent:(NSEvent *)event { [self touchesBeganWithEvent:event]; }
- (void)_touchesMovedWithEvent:(NSEvent *)event { [self touchesMovedWithEvent:event]; }
- (void)_touchesEndedWithEvent:(NSEvent *)event { [self touchesEndedWithEvent:event]; }
- (void)_touchesCancelledWithEvent:(NSEvent *)event { [self touchesCancelledWithEvent:event]; }

#define FORWARD_TOUCH(method) \
    - (void)method:(NSEvent *)event \
    { \
        (void)PearsResponderForwardEvent(self, _cmd, event); \
    }
FORWARD_TOUCH(touchesBeganWithEvent)
FORWARD_TOUCH(touchesMovedWithEvent)
FORWARD_TOUCH(touchesEndedWithEvent)
FORWARD_TOUCH(touchesCancelledWithEvent)

FORWARD_TOUCH(magnifyWithEvent)
FORWARD_TOUCH(rotateWithEvent)
FORWARD_TOUCH(swipeWithEvent)
FORWARD_TOUCH(beginGestureWithEvent)
FORWARD_TOUCH(endGestureWithEvent)
FORWARD_TOUCH(smartMagnifyWithEvent)
#undef FORWARD_TOUCH

// Read through the accessor so subclasses can provide a dynamic successor.
#define FORWARD_EVENT(method) \
    - (void)method:(NSEvent *)event \
    { \
        (void)PearsResponderForwardEvent(self, _cmd, event); \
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
FORWARD_EVENT(mouseCancelled)
FORWARD_EVENT(contextMenuKeyDown)
FORWARD_EVENT(pressureChangeWithEvent)
FORWARD_EVENT(scrollWheel)
#undef FORWARD_EVENT

- (void)noResponderFor:(SEL)selector
{
    // Tahoe beeps for an unhandled key-down, but not for other selectors.
    if (selector == @selector(keyDown:)) {
        // Prefer the in-process sound backend so the beep follows AppKit's
        // configured output device and volume. Keep NSBeep as a host fallback.
        NSSound *sound = [NSSound soundNamed:@"Beep"];
        if (sound != nil && [sound play])
            return;
        void (*beep)(void) = (void (*)(void))dlsym(RTLD_DEFAULT, "NSBeep");
        if (beep != NULL)
            beep();
    }
}

@end
