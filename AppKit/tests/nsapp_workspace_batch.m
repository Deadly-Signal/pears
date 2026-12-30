// SPDX-License-Identifier: MIT
// Focused model checks for application lifecycle, document MRU, and batch validation.
#import <AppKit/NSApplication.h>
#import <AppKit/NSDocumentController.h>
#import <AppKit/NSWorkspace.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSURL.h>

@interface PearsLifecycleDelegate : NSObject
@property (nonatomic) NSUInteger willLaunch;
@property (nonatomic) NSUInteger willTerminate;
- (void)applicationDidFinishLaunching:(id)application;
- (void)applicationWillTerminate:(id)application;
@end

@implementation PearsLifecycleDelegate
- (void)applicationDidFinishLaunching:(id)application
{
    (void)application;
    self.willLaunch++;
}
- (void)applicationWillTerminate:(id)application
{
    (void)application;
    self.willTerminate++;
}
@end

int main(void)
{
    NSDocumentController *documents = [[NSDocumentController alloc] init];
    documents.autosavingDelay = 12.5;
    if (documents.autosavingDelay != 12.5 || documents.hasEditedDocuments)
        return 1;
    documents.autosavingDelay = -1.0;
    if (documents.autosavingDelay != 12.5)
        return 2;
    NSURL *url = [NSURL fileURLWithPath:@"/batch/item"];
    [documents noteNewRecentDocumentURL:url];
    [documents noteNewRecentDocumentURL:url];
    if (documents.recentDocumentURLs.count != 1)
        return 3;

    NSError *error = nil;
    if ([[NSWorkspace sharedWorkspace] openURLs:@[] withApplicationAtURL:nil
            options:0 configuration:nil error:&error] != nil || error == nil)
        return 4;
    error = nil;
    if ([[NSWorkspace sharedWorkspace] openURLs:@[(NSURL *)(id)@1]
            withApplicationAtURL:nil options:0 configuration:nil error:&error] != nil ||
        error == nil)
        return 5;

    NSApplication *application = [[NSApplication alloc] init];
    PearsLifecycleDelegate *delegate = [[PearsLifecycleDelegate alloc] init];
    [application setDelegate:delegate];
    [application finishLaunching];
    [application finishLaunching];
    if (delegate.willLaunch != 1 || application.isRunning)
        return 6;
    [application run];
    [application terminate:nil];
    if (application.isRunning || delegate.willTerminate != 1)
        return 7;
    return 0;
}
