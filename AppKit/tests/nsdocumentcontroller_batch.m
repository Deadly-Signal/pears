// SPDX-License-Identifier: MIT
// Batch checks for document-controller ordering, recent persistence, and callbacks.
#import <AppKit/NSDocumentController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSUserDefaults.h>

@interface PearsBatchDocument : NSObject
@property (retain) NSURL *fileURL;
@property (nonatomic) BOOL documentEdited;
- (void)close;
- (void)saveDocument:(id)sender;
@end

@implementation PearsBatchDocument
@synthesize fileURL;
- (BOOL)isDocumentEdited { return self.documentEdited; }
- (void)close { [[NSDocumentController sharedDocumentController] removeDocument:(id)self]; }
- (void)saveDocument:(id)sender { (void)sender; self.documentEdited = NO; }
@end

int main(void)
{
    NSDocumentController *controller = [[NSDocumentController alloc] init];
    PearsBatchDocument *document = [[PearsBatchDocument alloc] init];
    document.fileURL = [NSURL fileURLWithPath:@"/documents/batch.txt"];
    document.documentEdited = YES;
    controller.autosavingDelay = 12.5;
    [controller addDocument:(id)document];
    if (controller.autosavingDelay != 12.5 || !controller.hasEditedDocuments)
        return 1;
    [controller saveAllDocuments:nil];
    if (controller.hasEditedDocuments)
        return 2;
    [controller noteNewRecentDocumentURL:document.fileURL];
    if (controller.recentDocumentURLs.count != 1)
        return 3;
    [controller clearRecentDocuments:nil];
    if (controller.recentDocumentURLs.count != 0 ||
        [[NSUserDefaults standardUserDefaults] objectForKey:@"NSRecentDocumentURLs"] != nil)
        return 4;
    return [controller closeAllDocuments] ? 0 : 5;
}
