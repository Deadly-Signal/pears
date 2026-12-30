// SPDX-License-Identifier: MIT
// Exercise synchronous and deferred application termination decisions.
#import <AppKit/NSApplication.h>

@interface TerminationDelegateProbe : NSObject
@property (nonatomic) NSInteger response;
@property (nonatomic) NSInteger requestCount;
@property (nonatomic) NSInteger hideCount;
@property (nonatomic) NSInteger unhideCount;
- (NSInteger)applicationShouldTerminate:(NSApplication *)application;
- (void)applicationDidHide:(NSApplication *)application;
- (void)applicationDidUnhide:(NSApplication *)application;
@end

@implementation TerminationDelegateProbe
- (NSInteger)applicationShouldTerminate:(NSApplication *)application
{
    (void)application;
    self.requestCount++;
    return self.response;
}
- (void)applicationDidHide:(NSApplication *)application
{
    self.hideCount++;
    [application hide:nil];
}
- (void)applicationDidUnhide:(NSApplication *)application
{
    self.unhideCount++;
    [application unhide:nil];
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

    [application activate];
    [application hide:nil];
    if (!application.isHidden || application.isActive || delegate.hideCount != 1)
        return 5;
    [application unhide:nil];
    if (application.isHidden || delegate.unhideCount != 1)
        return 6;
    return 0;
}
