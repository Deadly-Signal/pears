// SPDX-License-Identifier: MIT
// Focused workspace and document-controller service/model regression checks.
#import <AppKit/NSDocumentController.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSWorkspace.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSURL.h>

@interface PearsRecentDocumentFixture : NSObject
@property (retain) NSURL *fileURL;
@end

@implementation PearsRecentDocumentFixture
@synthesize fileURL;
- (void)close {}
@end

int main(void)
{
    NSWorkspace *workspace = [NSWorkspace sharedWorkspace];
    if (workspace.runningApplications == nil ||
        [workspace openURL:[NSURL URLWithString:@"relative/path"]])
        return 1;

    NSDocumentController *controller = [[NSDocumentController alloc] init];
    PearsRecentDocumentFixture *document = [[PearsRecentDocumentFixture alloc] init];
    NSURL *url = [NSURL fileURLWithPath:@"/documents/report.txt"];
    document.fileURL = url;
    [controller addDocument:(NSDocument *)document];
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Recent"];
    [controller populateOpenRecentMenu:menu];
    if (menu.numberOfItems != 1 ||
        ![[menu itemAtIndex:0].title isEqualToString:@"report.txt"] ||
        ![[[menu itemAtIndex:0] representedObject] isEqual:url])
        return 2;

    [controller clearRecentDocuments:nil];
    [controller populateOpenRecentMenu:menu];
    if (menu.numberOfItems != 0)
        return 3;
    [controller removeDocument:(NSDocument *)document];
    return 0;
}
