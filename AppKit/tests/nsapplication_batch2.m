// SPDX-License-Identifier: MIT
// Regression coverage for deferred application termination and service routing.
#import <AppKit/NSApplication.h>
#import <Foundation/NSString.h>

@interface NSApplicationBatch2Probe : NSObject
@property (nonatomic) NSInteger terminationRequests;
@property (nonatomic) NSInteger terminationCallbacks;
- (NSInteger)applicationShouldTerminate:(NSApplication *)application;
- (void)applicationWillTerminate:(NSApplication *)application;
@end

@implementation NSApplicationBatch2Probe
- (NSInteger)applicationShouldTerminate:(NSApplication *)application
{
    (void)application;
    self.terminationRequests++;
    return 2; // NSTerminateLater
}
- (void)applicationWillTerminate:(NSApplication *)application
{
    (void)application;
    self.terminationCallbacks++;
}
@end

@interface NSApplication (Batch2Surface)
- (void)setDelegate:(id)delegate;
- (void)replyToApplicationShouldTerminate:(BOOL)shouldTerminate;
- (id)validRequestorForSendType:(NSString *)sendType returnType:(NSString *)returnType;
- (void)setServicesProvider:(id)provider;
- (void)registerServicesMenuSendTypes:(NSArray *)sendTypes returnTypes:(NSArray *)returnTypes;
@end

@interface NSApplicationBatch2Service : NSObject
- (void)readSelectionFromPasteboard:(id)pasteboard;
- (void)writeSelectionToPasteboard:(id)pasteboard;
@end
@implementation NSApplicationBatch2Service
- (void)readSelectionFromPasteboard:(id)pasteboard { (void)pasteboard; }
- (void)writeSelectionToPasteboard:(id)pasteboard { (void)pasteboard; }
@end

int main(void)
{
    NSApplication *application = [[NSApplication alloc] init];
    NSApplicationBatch2Probe *delegate = [[NSApplicationBatch2Probe alloc] init];
    [application setDelegate:delegate];
    NSApplicationBatch2Service *provider = [[NSApplicationBatch2Service alloc] init];
    [application setServicesProvider:provider];
    [application registerServicesMenuSendTypes:@[@"public.text"]
                                    returnTypes:@[@"public.data"]];
    if ([application validRequestorForSendType:@"public.text"
                                    returnType:@"public.data"] != provider ||
        [application validRequestorForSendType:@"public.image"
                                    returnType:@"public.data"] != nil)
        return 1;

    [application terminate:nil];
    if (delegate.terminationRequests != 1 || delegate.terminationCallbacks != 0 ||
        !application.isRunning)
        return 2;
    [application replyToApplicationShouldTerminate:NO];
    [application replyToApplicationShouldTerminate:YES];
    if (delegate.terminationCallbacks != 0 || !application.isRunning)
        return 3;

    [application terminate:nil];
    if (delegate.terminationRequests != 2)
        return 4;
    [application replyToApplicationShouldTerminate:YES];
    if (delegate.terminationCallbacks != 1 || application.isRunning)
        return 5;
    [application replyToApplicationShouldTerminate:YES];
    return delegate.terminationCallbacks == 1 ? 0 : 6;
}
