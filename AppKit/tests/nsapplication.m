// SPDX-License-Identifier: MIT
// Exercise synchronous and deferred application termination decisions.
#import <AppKit/NSApplication.h>
#import <Foundation/NSNotification.h>

@interface TerminationDelegateProbe : NSObject
@property (nonatomic) NSInteger response;
@property (nonatomic) NSInteger requestCount;
@property (nonatomic) NSInteger hideCount;
@property (nonatomic) NSInteger unhideCount;
@property (nonatomic) NSInteger terminateCount;
@property (nonatomic) NSInteger launchCount;
@property (nonatomic, strong) NSMutableArray *events;
- (void)applicationDidFinishLaunching:(NSApplication *)application;
- (NSInteger)applicationShouldTerminate:(NSApplication *)application;
- (void)applicationDidHide:(NSApplication *)application;
- (void)applicationDidUnhide:(NSApplication *)application;
- (void)applicationWillTerminate:(NSApplication *)application;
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
- (void)applicationWillTerminate:(NSApplication *)application
{
    (void)application;
    self.terminateCount++;
    [self.events addObject:@"delegate"];
}
- (void)applicationDidFinishLaunching:(NSApplication *)application
{
    self.launchCount++;
    [application finishLaunching];
}
@end

@interface NSApplication (TerminationFixture)
- (void)setDelegate:(id)delegate;
- (NSMutableArray *)pearsMutableOrderedWindows;
@end

@interface TerminationWindowProbe : NSObject
@property (nonatomic, weak) NSApplication *application;
@property (nonatomic, strong) NSMutableArray *events;
@property (nonatomic, copy) NSString *name;
- (void)close;
@end

@implementation TerminationWindowProbe
- (void)close
{
    [self.events addObject:self.name];
    [[self.application pearsMutableOrderedWindows] removeObject:self];
}
@end

int main(void)
{
    NSApplication *application = [[NSApplication alloc] init];
    TerminationDelegateProbe *delegate = [[TerminationDelegateProbe alloc] init];
    delegate.events = [[NSMutableArray alloc] init];
    [application setDelegate:delegate];

    [application finishLaunching];
    [application finishLaunching];
    if (delegate.launchCount != 1)
        return 8;

    delegate.response = 0;
    [application terminate:nil];
    if (delegate.requestCount != 1 || application.isRunning)
        return 1;

    delegate.response = 1;
    TerminationWindowProbe *firstWindow = [[TerminationWindowProbe alloc] init];
    firstWindow.application = application;
    firstWindow.events = delegate.events;
    firstWindow.name = @"first";
    TerminationWindowProbe *secondWindow = [[TerminationWindowProbe alloc] init];
    secondWindow.application = application;
    secondWindow.events = delegate.events;
    secondWindow.name = @"second";
    [[application pearsMutableOrderedWindows] addObject:firstWindow];
    [[application pearsMutableOrderedWindows] addObject:secondWindow];
    id willObserver = [[NSNotificationCenter defaultCenter]
        addObserverForName:NSApplicationWillTerminateNotification object:application
        queue:nil usingBlock:^(NSNotification *notification) {
            (void)notification;
            [delegate.events addObject:@"will-notification"];
        }];
    id didObserver = [[NSNotificationCenter defaultCenter]
        addObserverForName:NSApplicationDidTerminateNotification object:application
        queue:nil usingBlock:^(NSNotification *notification) {
            (void)notification;
            [delegate.events addObject:@"did-notification"];
        }];
    [application terminate:nil];
    [[NSNotificationCenter defaultCenter] removeObserver:willObserver];
    [[NSNotificationCenter defaultCenter] removeObserver:didObserver];
    if (delegate.requestCount != 2 || application.isRunning ||
        delegate.events.count != 5 ||
        ![delegate.events[0] isEqual:@"second"] ||
        ![delegate.events[1] isEqual:@"first"] ||
        ![delegate.events[2] isEqual:@"delegate"] ||
        ![delegate.events[3] isEqual:@"will-notification"] ||
        ![delegate.events[4] isEqual:@"did-notification"])
        return 2;

    delegate.response = 2;
    [application terminate:nil];
    [application terminate:nil];
    if (delegate.requestCount != 3 || application.isRunning)
        return 3;
    [application replyToApplicationShouldTerminate:NO];
    [application replyToApplicationShouldTerminate:YES];
    if (application.isRunning || delegate.terminateCount != 1)
        return 4;

    [application activate];
    if (application.occlusionState != 0)
        return 5;
    [application hide:nil];
    if (!application.isHidden || application.isActive || delegate.hideCount != 1 ||
        application.occlusionState != 0)
        return 6;
    [application unhide:nil];
    if (application.isHidden || delegate.unhideCount != 1)
        return 7;
    [application hide:nil];
    [application activate];
    if (application.isHidden || !application.isActive || delegate.unhideCount != 2)
        return 9;
    return 0;
}
