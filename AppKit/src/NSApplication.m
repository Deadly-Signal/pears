// SPDX-License-Identifier: MIT
#import <AppKit/NSApplication.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSLock.h>
#import <Foundation/NSRunLoop.h>
#import <objc/message.h>
#import <objc/runtime.h>
#include "window/window_events.h"

NSApplication *NSApp;

@interface NSEvent (PearsWindowAssociation)
- (void)pearsSetWindow:(NSWindow *)window;
@end

static char PearsApplicationEventQueueKey;
static char PearsApplicationEventWindowsKey;
static char PearsApplicationEventConditionKey;
static char PearsApplicationModalStackKey;

@interface PearsApplicationModalState : NSObject
@property (nonatomic, strong) NSWindow *window;
@property (nonatomic) NSInteger returnCode;
@property (nonatomic) BOOL finished;
@end
@implementation PearsApplicationModalState
@end

static NSMutableArray *PearsApplicationEventQueue(NSApplication *application, BOOL create)
{
    NSMutableArray *queue = objc_getAssociatedObject(application,
                                                      &PearsApplicationEventQueueKey);
    if (queue == nil && create) {
        queue = [[NSMutableArray alloc] init];
        objc_setAssociatedObject(application, &PearsApplicationEventQueueKey, queue,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return queue;
}

static NSMapTable *PearsApplicationEventWindows(NSApplication *application, BOOL create)
{
    NSMapTable *windows = objc_getAssociatedObject(application,
                                                    &PearsApplicationEventWindowsKey);
    if (windows == nil && create) {
        windows = [NSMapTable weakToWeakObjectsMapTable];
        objc_setAssociatedObject(application, &PearsApplicationEventWindowsKey, windows,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return windows;
}

static NSCondition *PearsApplicationEventCondition(NSApplication *application, BOOL create)
{
    NSCondition *condition;
    @synchronized (application) {
        condition = objc_getAssociatedObject(application, &PearsApplicationEventConditionKey);
        if (condition == nil && create) {
            condition = [[NSCondition alloc] init];
            objc_setAssociatedObject(application, &PearsApplicationEventConditionKey, condition,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }
    return condition;
}

static BOOL PearsEventMatchesMask(NSEvent *event, NSEventMask mask)
{
    if (event == nil)
        return NO;
    if (mask == NSEventMaskAny)
        return YES;
    NSUInteger type = (NSUInteger)event.type;
    return type < 64 && (mask & (1ULL << type)) != 0;
}

static NSMutableArray *PearsApplicationModalStack(NSApplication *application, BOOL create)
{
    NSMutableArray *stack = objc_getAssociatedObject(application, &PearsApplicationModalStackKey);
    if (stack == nil && create) {
        @synchronized (application) {
            stack = objc_getAssociatedObject(application, &PearsApplicationModalStackKey);
            if (stack == nil) {
                stack = [[NSMutableArray alloc] init];
                objc_setAssociatedObject(application, &PearsApplicationModalStackKey, stack,
                                         OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
        }
    }
    return stack;
}

@interface NSWindow (PearsApplicationWindowState)
- (void)pearsSetKeyWindowFlag:(BOOL)key;
- (void)pearsSetMainWindowFlag:(BOOL)main;
@end

@implementation NSApplication
+ (NSApplication *)sharedApplication
{
    @synchronized(self) {
        if (NSApp == nil)
            NSApp = [[self alloc] init];
        return NSApp;
    }
}
- (NSWindow *)keyWindow { return _keyWindow; }
- (NSWindow *)mainWindow { return _mainWindow; }
- (NSWindow *)modalWindow
{
    @synchronized (self) {
        return [PearsApplicationModalStack(self, NO).lastObject window];
    }
}

- (void)pearsWindowDidBecomeKey:(NSWindow *)window
{
    if (window == nil || _keyWindow == window)
        return;
    NSWindow *previous = _keyWindow;
    [previous pearsSetKeyWindowFlag:NO];
    _previousKeyWindowX = previous;
    _keyWindow = window;
    [window pearsSetKeyWindowFlag:YES];
}

- (void)pearsWindowDidResignKey:(NSWindow *)window
{
    if (_keyWindow != window)
        return;
    [window pearsSetKeyWindowFlag:NO];
    _keyWindow = nil;

    NSWindow *previous = _previousKeyWindowX;
    if (previous != nil && previous != window && previous.isVisible &&
        [previous canBecomeKeyWindow]) {
        _previousKeyWindowX = nil;
        [previous makeKeyWindow];
    }
}

- (void)pearsWindowDidBecomeMain:(NSWindow *)window
{
    if (window == nil || _mainWindow == window)
        return;
    [_mainWindow pearsSetMainWindowFlag:NO];
    _mainWindow = window;
    [window pearsSetMainWindowFlag:YES];
}

- (void)pearsWindowDidResignMain:(NSWindow *)window
{
    if (_mainWindow != window)
        return;
    [window pearsSetMainWindowFlag:NO];
    _mainWindow = nil;
}

- (void)pearsWindowDidClose:(NSWindow *)window
{
    [self pearsWindowDidResignKey:window];
    [self pearsWindowDidResignMain:window];
    if (_previousKeyWindowX == window)
        _previousKeyWindowX = nil;
}
- (void)run
{
    @synchronized (self) {
        if (_running)
            return;
        _running = YES;
    }
    [self finishLaunching];
    NSRunLoop *runLoop = [NSRunLoop currentRunLoop];
    for (;;) {
        @synchronized (self) {
            if (!_running)
                break;
        }
        @autoreleasepool {
            NSDate *pollDeadline = [NSDate dateWithTimeIntervalSinceNow:0.01];
            NSEvent *event = [self nextEventMatchingMask:NSEventMaskAny
                untilDate:pollDeadline inMode:NSDefaultRunLoopMode dequeue:YES];
            if (event != nil)
                [self sendEvent:event];
            else
                (void)[runLoop runMode:NSDefaultRunLoopMode
                             beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
        }
    }
}
- (void)finishLaunching
{
    if (_appFlags._finishedLaunching)
        return;
    _appFlags._finishedLaunching = YES;
}
- (BOOL)isRunning
{
    @synchronized (self) { return _running; }
}
- (NSEvent *)nextEventMatchingMask:(NSEventMask)mask untilDate:(NSDate *)expiration
                            inMode:(NSString *)mode dequeue:(BOOL)dequeue
{
    NSRunLoop *runLoop = [NSRunLoop currentRunLoop];
    NSString *runLoopMode = mode ?: NSDefaultRunLoopMode;
    for (;;) {
        NSCondition *condition = PearsApplicationEventCondition(self, YES);
        [condition lock];
        {
            NSMutableArray *queue = PearsApplicationEventQueue(self, NO);
            for (NSUInteger index = 0; index < queue.count; index++) {
                NSEvent *event = [queue objectAtIndex:index];
                if (!PearsEventMatchesMask(event, mask))
                    continue;
                if (dequeue)
                    [queue removeObjectAtIndex:index];
                [condition unlock];
                return event;
            }
            if (expiration != nil && expiration.timeIntervalSinceNow <= 0.0) {
                [condition unlock];
                return nil;
            }
            NSDate *wakeDate = [NSDate dateWithTimeIntervalSinceNow:0.01];
            if (expiration != nil && expiration.timeIntervalSinceNow < 0.01)
                wakeDate = expiration;
            (void)[condition waitUntilDate:wakeDate];
        }
        [condition unlock];

        int result = pears_window_poll_event();
        if (result < 0)
            return nil;
        if (result > 0)
            continue;

        (void)[runLoop runMode:runLoopMode
                     beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
    }
}

- (void)postEvent:(NSEvent *)event atStart:(BOOL)atStart
{
    if (event == nil)
        return;
    NSCondition *condition = PearsApplicationEventCondition(self, YES);
    [condition lock];
    {
        NSMutableArray *queue = PearsApplicationEventQueue(self, YES);
        if (atStart)
            [queue insertObject:event atIndex:0];
        else
            [queue addObject:event];
        [condition signal];
    }
    [condition unlock];
}

- (void)pearsQueueEvent:(NSEvent *)event forWindow:(NSWindow *)window
{
    if (event == nil || window == nil)
        return;
    [event pearsSetWindow:window];
    NSCondition *condition = PearsApplicationEventCondition(self, YES);
    [condition lock];
    {
        [PearsApplicationEventWindows(self, YES) setObject:window forKey:event];
        [PearsApplicationEventQueue(self, YES) addObject:event];
        [condition signal];
    }
    [condition unlock];
}

- (void)sendEvent:(NSEvent *)event
{
    if (event == nil)
        return;
    NSWindow *window = nil;
    NSCondition *condition = PearsApplicationEventCondition(self, YES);
    [condition lock];
    {
        NSMapTable *windows = PearsApplicationEventWindows(self, NO);
        window = [windows objectForKey:event];
        [windows removeObjectForKey:event];
    }
    [condition unlock];
    if (window == nil)
        window = event.window;
    if (event.type == NSEventTypeKeyDown || event.type == NSEventTypeKeyUp ||
        event.type == NSEventTypeFlagsChanged) {
        NSWindow *keyWindow = self.keyWindow;
        if (keyWindow != nil)
            window = keyWindow;
    }
    NSWindow *modal = self.modalWindow;
    if (modal != nil && window != modal)
        return;
    [window sendEvent:event];
}
- (NSInteger)runModalForWindow:(NSWindow *)window
{
    if (window == nil)
        return 0;
    PearsApplicationModalState *state = [[PearsApplicationModalState alloc] init];
    state.window = window;
    state.returnCode = 0;
    NSMutableArray *stack = PearsApplicationModalStack(self, YES);
    @synchronized (self) { [stack addObject:state]; }

    NSWindow *previousKeyWindow = self.keyWindow;
    if (!window.isVisible)
        [window makeKeyAndOrderFront:nil];
    else
        [window makeKeyWindow];

    NSRunLoop *runLoop = [NSRunLoop currentRunLoop];
    while (YES) {
        @synchronized (self) {
            if (state.finished)
                break;
        }
        @autoreleasepool {
            NSEvent *event = [self nextEventMatchingMask:NSEventMaskAny
                untilDate:[NSDate dateWithTimeIntervalSinceNow:0.01]
                inMode:NSDefaultRunLoopMode dequeue:YES];
            if (event != nil)
                [self sendEvent:event];
            else
                (void)[runLoop runMode:NSDefaultRunLoopMode
                             beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
        }
    }

    @synchronized (self) {
        if (stack.lastObject == state)
            [stack removeLastObject];
        else
            [stack removeObjectIdenticalTo:state];
    }
    if (previousKeyWindow != nil && previousKeyWindow != window && previousKeyWindow.isVisible &&
        [previousKeyWindow canBecomeKeyWindow])
        [previousKeyWindow makeKeyWindow];
    return state.returnCode;
}
- (void)stopModal
{
    [self stopModalWithCode:-1000];
}
- (void)stopModalWithCode:(NSInteger)returnCode
{
    @synchronized (self) {
        PearsApplicationModalState *state = PearsApplicationModalStack(self, NO).lastObject;
        if (state == nil || state.finished)
            return;
        state.returnCode = returnCode;
        state.finished = YES;
    }
    NSCondition *condition = PearsApplicationEventCondition(self, NO);
    if (condition != nil) {
        [condition lock];
        [condition broadcast];
        [condition unlock];
    }
}
- (void)abortModal
{
    [self stopModalWithCode:-1001];
}
- (void)stop:(id)sender
{
    (void)sender;
    [self stopModalWithCode:-1000];
    @synchronized (self) { _running = NO; }
    NSCondition *condition = PearsApplicationEventCondition(self, NO);
    if (condition != nil) {
        [condition lock];
        [condition broadcast];
        [condition unlock];
    }
}
@end
