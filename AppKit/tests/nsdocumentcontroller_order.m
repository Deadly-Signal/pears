// SPDX-License-Identifier: MIT
// Verify MRU registration, URL identity, and recent URL validation.
#import <AppKit/NSDocumentController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSURL.h>

@interface PearsDocumentFixture : NSObject
@property (retain) NSURL *fileURL;
@end

@implementation PearsDocumentFixture
@synthesize fileURL;
@end

int main(void)
{
    NSDocumentController *controller = [[NSDocumentController alloc] init];
    PearsDocumentFixture *first = [[PearsDocumentFixture alloc] init];
    PearsDocumentFixture *second = [[PearsDocumentFixture alloc] init];
    NSURL *url = [NSURL fileURLWithPath:@"/documents/first.txt"];
    NSURL *remoteURL = [NSURL URLWithString:@"https://example.invalid/file"];
    id openError = nil;

    first.fileURL = url;
    second.fileURL = remoteURL;
    [controller addDocument:(NSDocument *)first];
    [controller addDocument:(NSDocument *)second];
    if (controller.currentDocument != (NSDocument *)second ||
        [controller documentForURL:url] != (NSDocument *)first)
        return 1;
    [controller addDocument:(NSDocument *)first];
    if (controller.currentDocument != (NSDocument *)first ||
        controller.documents.count != 2)
        return 2;

    [controller noteNewRecentDocumentURL:url];
    [controller noteNewRecentDocumentURL:url];
    [controller noteNewRecentDocumentURL:remoteURL];
    if (controller.recentDocumentURLs.count != 1 ||
        ![controller.recentDocumentURLs[0] isEqual:url])
        return 3;
    if ([controller openDocumentWithContentsOfURL:remoteURL display:NO
        error:&openError] != nil || openError == nil)
        return 6;
    [controller removeDocument:(NSDocument *)first];
    if ([controller documentForURL:url] != nil ||
        controller.currentDocument != (NSDocument *)second)
        return 4;
    [controller clearRecentDocuments:nil];
    if (controller.recentDocumentURLs.count != 0)
        return 5;
    return 0;
}
