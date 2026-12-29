// SPDX-License-Identifier: MIT
#import <AppKit/NSApplication.h>
#include <unistd.h>
#include "window/window_events.h"

NSApplication *NSApp;

@implementation NSApplication {
    BOOL _running;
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
    _running = YES;
    while (_running) {
        @autoreleasepool {
            // A short sleep prevents a busy loop until the transport exposes
            // a blocking wakeup with stop support.
            int result = pears_window_poll_event();
            if (result <= 0)
                usleep(10000);
        }
    }
}
- (void)stop:(id)sender
{
    (void)sender;
    _running = NO;
}
@end
