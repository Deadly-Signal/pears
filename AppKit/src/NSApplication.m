// SPDX-License-Identifier: MIT
#import <AppKit/NSApplication.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSRunLoop.h>
#import <objc/runtime.h>
#include "window/window_events.h"

NSApplication *NSApp;

@interface NSEvent (PearsWindowAssociation)
- (void)pearsSetWindow:(NSWindow *)window;
@end

static char PearsApplicationEventQueueKey;
static char PearsApplicationEventWindowsKey;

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

static BOOL PearsEventMatchesMask(NSEvent *event, NSEventMask mask)
{
    if (event == nil)
        return NO;
    if (mask == NSEventMaskAny)
        return YES;
    NSUInteger type = (NSUInteger)event.type;
    return type < 64 && (mask & (1ULL << type)) != 0;
}

@implementation NSApplication {
    BOOL _running;
    BOOL _finishedLaunching;
}
+ (NSApplication *)sharedApplication
{
    @synchronized(self) {
        if (NSApp == nil)
            NSApp = [[self alloc] init];
        return NSApp;
    }
}
- (void)run
{
    if (_running)
        return;
    [self finishLaunching];
    _running = YES;
    NSRunLoop *runLoop = [NSRunLoop currentRunLoop];
    while (_running) {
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
    if (_finishedLaunching)
        return;
    _finishedLaunching = YES;
}
- (BOOL)isRunning { return _running; }
- (NSEvent *)nextEventMatchingMask:(NSEventMask)mask untilDate:(NSDate *)expiration
                            inMode:(NSString *)mode dequeue:(BOOL)dequeue
{
    NSRunLoop *runLoop = [NSRunLoop currentRunLoop];
    NSString *runLoopMode = mode ?: NSDefaultRunLoopMode;
    for (;;) {
        @synchronized (self) {
            NSMutableArray *queue = PearsApplicationEventQueue(self, NO);
            for (NSUInteger index = 0; index < queue.count; index++) {
                NSEvent *event = [queue objectAtIndex:index];
                if (!PearsEventMatchesMask(event, mask))
                    continue;
                if (dequeue)
                    [queue removeObjectAtIndex:index];
                return event;
            }
        }

        if (expiration != nil && expiration.timeIntervalSinceNow <= 0.0)
            return nil;
        int result = pears_window_poll_event();
        if (result < 0)
            return nil;
        if (result > 0)
            continue;

        NSDate *runLoopDeadline = [NSDate dateWithTimeIntervalSinceNow:0.01];
        if (expiration != nil && expiration.timeIntervalSinceNow < 0.01)
            runLoopDeadline = expiration;
        (void)[runLoop runMode:runLoopMode beforeDate:runLoopDeadline];
    }
}

- (void)postEvent:(NSEvent *)event atStart:(BOOL)atStart
{
    if (event == nil)
        return;
    @synchronized (self) {
        NSMutableArray *queue = PearsApplicationEventQueue(self, YES);
        if (atStart)
            [queue insertObject:event atIndex:0];
        else
            [queue addObject:event];
    }
}

- (void)pearsQueueEvent:(NSEvent *)event forWindow:(NSWindow *)window
{
    if (event == nil || window == nil)
        return;
    [event pearsSetWindow:window];
    @synchronized (self) {
        [PearsApplicationEventWindows(self, YES) setObject:window forKey:event];
        [PearsApplicationEventQueue(self, YES) addObject:event];
    }
}

- (void)sendEvent:(NSEvent *)event
{
    if (event == nil)
        return;
    NSWindow *window = nil;
    @synchronized (self) {
        NSMapTable *windows = PearsApplicationEventWindows(self, NO);
        window = [windows objectForKey:event];
        [windows removeObjectForKey:event];
    }
    if (window == nil)
        window = event.window;
    [window sendEvent:event];
}
- (void)stop:(id)sender
{
    (void)sender;
    _running = NO;
}
@end
