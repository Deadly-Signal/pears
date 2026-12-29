// SPDX-License-Identifier: MIT
// Covers open-panel option and result state; panel presentation is not tested.
#import <AppKit/NSOpenPanel.h>
#import <Foundation/NSURL.h>

int main(void)
{
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    if (panel == nil || !panel.canChooseFiles || panel.canChooseDirectories ||
        panel.allowsMultipleSelection || !panel.resolvesAliases)
        return 1;

    panel.canChooseDirectories = YES;
    panel.allowsMultipleSelection = YES;
    panel.canChooseFiles = NO;
    panel.canResolveUbiquitousConflicts = YES;
    panel.canDownloadUbiquitousContents = YES;
    panel.accessoryViewDisclosed = YES;
    panel.finalURLs = @[[NSURL fileURLWithPath:@"/Users/example/one.txt"],
                        [NSURL fileURLWithPath:@"/Users/example/two.txt"]];
    if (!panel.canChooseDirectories || !panel.allowsMultipleSelection ||
        panel.canChooseFiles || !panel.canResolveUbiquitousConflicts ||
        !panel.canDownloadUbiquitousContents || !panel.isAccessoryViewDisclosed ||
        panel.URLs.count != 2 || panel.filenames.count != 2)
        return 2;

    panel.allowedContentTypes = @[];
    panel.tagNames = @[@"Review"];
    panel.title = @"Choose a document";
    return panel.allowedContentTypes.count == 0 &&
        [panel.tagNames.firstObject isEqualToString:@"Review"] &&
        [panel.title isEqualToString:@"Choose a document"] ? 0 : 3;
}
