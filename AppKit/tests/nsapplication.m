// SPDX-License-Identifier: MIT
// Exercise synchronous and deferred application termination decisions.
#import <AppKit/NSApplication.h>

@interface TerminationDelegateProbe : NSObject
@property (nonatomic) NSInteger response;
@property (nonatomic) NSInteger requestCount;
- (NSInteger)applicationShouldTerminate:(NSApplication *)application;
@end

@implementation TerminationDelegateProbe
- (NSInteger)applicationShouldTerminate:(NSApplication *)application
{
    (void)application;
    self.requestCount++;
    return self.response;
}
@end

@interface NSApplication (TerminationFixture)
- (void)setDelegate:(id)delegate;
@end

int main(void)
{
    NSApplication *application = [[NSApplication alloc] init];
    TerminationDelegateProbe *delegate = [[TerminationDelegateProbe alloc] init];
    [application setDelegate:delegate];

    delegate.response = 0;
    [application terminate:nil];
    if (delegate.requestCount != 1 || application.isRunning)
        return 1;

    delegate.response = 1;
    [application terminate:nil];
    if (delegate.requestCount != 2 || application.isRunning)
        return 2;

    delegate.response = 2;
    [application terminate:nil];
    [application terminate:nil];
    if (delegate.requestCount != 3 || application.isRunning)
        return 3;
    [application replyToApplicationShouldTerminate:NO];
    [application replyToApplicationShouldTerminate:YES];
    if (application.isRunning)
        return 4;
    return 0;
}
