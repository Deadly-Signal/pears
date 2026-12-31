// SPDX-License-Identifier: MIT
// Finder selection validation and document service smoke checks.
#import <AppKit/NSWorkspace.h>
#import <AppKit/NSDocumentController.h>
#import <AppKit/NSMenu.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSURL.h>

int main(void)
{
    NSWorkspace *workspace = [NSWorkspace sharedWorkspace];
    if ([workspace selectFile:@"relative/path" inFileViewerRootedAtPath:@"/"] ||
        [workspace selectFile:@"/tmp/item" inFileViewerRootedAtPath:@"relative"] ||
        [workspace selectFile:nil inFileViewerRootedAtPath:nil])
        return 1;

    NSInteger tag = -1;
    if ([workspace performFileOperation:@"NSWorkspaceMoveOperation"
        source:@"/tmp" destination:@"/var/tmp" files:@[@"item"] tag:&tag] &&
        tag <= 0)
        return 2;

    NSDocumentController *controller = [[NSDocumentController alloc] init];
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Recent"];
    [controller populateOpenRecentMenu:menu];
    if (menu.numberOfItems != 0)
        return 3;
    return 0;
}
