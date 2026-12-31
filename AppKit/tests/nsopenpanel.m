// SPDX-License-Identifier: MIT
// Covers open-panel option and result state; panel presentation is not tested.
#import <AppKit/NSOpenPanel.h>
#import <AppKit/NSView.h>
#import <Foundation/NSURL.h>

@interface TestOpenPanelDelegate : NSObject <NSOpenSavePanelDelegate>
@property BOOL acceptsURL;
@property NSUInteger validationCount;
@end

@implementation TestOpenPanelDelegate
- (BOOL)panel:(NSSavePanel *)panel validateURL:(NSURL *)url error:(NSError **)error
{
    (void)panel;
    (void)url;
    (void)error;
    self.validationCount++;
    return self.acceptsURL;
}
@end

@interface TestOpenPanelCompletion : NSObject
@property NSInteger result;
@property void *contextInfo;
@property BOOL called;
- (void)panelDidEnd:(NSOpenPanel *)panel returnCode:(NSInteger)result
         contextInfo:(void *)contextInfo;
@end

@implementation TestOpenPanelCompletion
- (void)panelDidEnd:(NSOpenPanel *)panel returnCode:(NSInteger)result
         contextInfo:(void *)contextInfo
{
    (void)panel;
    self.result = result;
    self.contextInfo = contextInfo;
    self.called = YES;
}
@end

int main(void)
{
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    if (panel == nil || !panel.canChooseFiles || panel.canChooseDirectories ||
        panel.allowsMultipleSelection || !panel.resolvesAliases)
        return 1;

    TestOpenPanelCompletion *completion = [[TestOpenPanelCompletion alloc] init];
    int context = 42;
    [panel beginForDirectory:@"/Users/example/Documents"
                        file:@"draft.txt"
                       types:@[@"txt"]
            modelessDelegate:completion
              didEndSelector:@selector(panelDidEnd:returnCode:contextInfo:)
                  contextInfo:&context];
    if (![panel.directoryURL.path isEqualToString:@"/Users/example/Documents"] ||
        ![panel.nameFieldStringValue isEqualToString:@"draft.txt"] ||
        panel.allowedContentTypes.count != 1 || !completion.called ||
        completion.result != 0 || completion.contextInfo != &context)
        return 13;

    panel.canChooseDirectories = YES;
    panel.allowsMultipleSelection = YES;
    panel.canChooseFiles = NO;
    panel.canResolveUbiquitousConflicts = YES;
    panel.canDownloadUbiquitousContents = YES;
    NSView *accessory = [[NSView alloc] init];
    panel.accessoryView = accessory;
    panel.accessoryViewDisclosed = YES;
    panel.finalURLs = @[[NSURL fileURLWithPath:@"/Users/example/../example/one.txt"],
                        [NSURL fileURLWithPath:@"/Users/example/two.txt"]];
    if (!panel.canChooseDirectories || !panel.allowsMultipleSelection ||
        panel.canChooseFiles || !panel.canResolveUbiquitousConflicts ||
        !panel.canDownloadUbiquitousContents || !panel.isAccessoryViewDisclosed ||
        panel.accessoryView != accessory)
        return 2;
    if (accessory.isHidden)
        return 16;
    panel.accessoryViewDisclosed = NO;
    if (panel.isAccessoryViewDisclosed || panel.accessoryView != accessory ||
        !accessory.isHidden)
        return 14;
    panel.accessoryViewDisclosed = YES;
    if (!panel.isAccessoryViewDisclosed || panel.accessoryView != accessory ||
        accessory.isHidden)
        return 15;

    panel.canChooseFiles = YES;
    panel.canChooseDirectories = NO;
    panel.allowsMultipleSelection = NO;
    panel.allowedContentTypes = @[@"txt"];
    if (panel.URLs.count != 1 || panel.filenames.count != 1 ||
        ![[[panel.URLs objectAtIndex:0] path] isEqualToString:@"/Users/example/one.txt"])
        return 3;

    panel.finalURLs = @[[NSURL fileURLWithPath:@"/Users/example/one.txt"],
                        [NSURL fileURLWithPath:@"/Users/example/two.txt"]];
    if (panel.URLs.count != 2 || panel.filenames.count != 2)
        return 8;

    panel.allowsMultipleSelection = YES;
    panel.finalURLs = @[[NSURL fileURLWithPath:@"/Users/example/one.txt"],
                        [NSURL fileURLWithPath:@"/Users/example/two.pdf"]];
    if (panel.URLs.count != 2 || panel.filenames.count != 2)
        return 4;

    panel.canChooseFiles = NO;
    panel.canChooseDirectories = YES;
    panel.finalURLs = @[[NSURL fileURLWithPath:@"/" isDirectory:YES],
                        [NSURL fileURLWithPath:@"/Users/example/one.txt"]];
    if (panel.URLs.count != 2 ||
        ![[[panel.URLs objectAtIndex:0] path] isEqualToString:@"/"])
        return 5;

    panel.canChooseDirectories = NO;
    if (panel.URLs.count != 2)
        return 6;

    panel.canChooseFiles = YES;
    panel.canChooseDirectories = YES;
    panel.allowsMultipleSelection = YES;
    panel.finalURLs = @[[NSURL fileURLWithPath:@"/Users/example/one.txt"],
                        [NSURL fileURLWithPath:@"/"]];
    if (panel.URLs.count != 2)
        return 10;
    // URL results are derived from current policy rather than cached, so
    // changing selection flags must immediately filter the existing results.
    panel.canChooseDirectories = NO;
    if (panel.URLs.count != 2 ||
        ![[[panel.URLs objectAtIndex:0] path] isEqualToString:@"/Users/example/one.txt"])
        return 11;
    panel.canChooseFiles = NO;
    if (panel.URLs.count != 2)
        return 12;

    panel.allowedContentTypes = @[];
    panel.tagNames = @[@"Review"];
    panel.title = @"Choose a document";
    return panel.allowedContentTypes.count == 0 &&
        [panel.tagNames.firstObject isEqualToString:@"Review"] &&
        [panel.title isEqualToString:@"Choose a document"] ? 0 : 7;
}
