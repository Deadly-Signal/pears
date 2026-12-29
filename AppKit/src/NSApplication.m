// SPDX-License-Identifier: MIT
#import <AppKit/NSApplication.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSRunLoop.h>
#include "window/window_events.h"

NSApplication *NSApp;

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
            int result = pears_window_poll_event();
            if (result <= 0) {
                // Run Foundation timers between server polls instead of
                // sleeping outside the application run loop.
                (void)[runLoop runMode:NSDefaultRunLoopMode
                             beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
            }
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
- (void)stop:(id)sender
{
    (void)sender;
    _running = NO;
}
@end
