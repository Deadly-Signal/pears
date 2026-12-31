// SPDX-License-Identifier: MIT
// Verify document-controller registration and singleton behavior.
#import <AppKit/NSDocumentController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSURL.h>

@interface ReviewCallbackProbe : NSObject {
    BOOL _called;
    BOOL _reviewed;
}
@property (readonly) BOOL called;
@property (readonly) BOOL reviewed;
- (void)controller:(NSDocumentController *)controller reviewed:(BOOL)reviewed
       contextInfo:(void *)contextInfo;
@end

@implementation ReviewCallbackProbe
- (BOOL)called { return _called; }
- (BOOL)reviewed { return _reviewed; }
- (void)controller:(NSDocumentController *)controller reviewed:(BOOL)reviewed
       contextInfo:(void *)contextInfo
{
    (void)controller;
    (void)contextInfo;
    _called = YES;
    _reviewed = reviewed;
}
@end

int main(void)
{
    NSDocumentController *controller = [[NSDocumentController alloc] init];
    NSObject *first = [[NSObject alloc] init];
    NSObject *second = [[NSObject alloc] init];

    if (controller.documents.count != 0 || controller.currentDocument != nil)
        return 1;
    [controller addDocument:(NSDocument *)first];
    [controller addDocument:(NSDocument *)first];
    [controller addDocument:(NSDocument *)second];
    if (controller.documents.count != 2 ||
        controller.documents[0] != first ||
        controller.currentDocument != (NSDocument *)second)
        return 2;
    [controller addDocument:(NSDocument *)first];
    if (controller.documents[0] != second ||
        controller.currentDocument != (NSDocument *)first)
        return 6;

    NSArray *snapshot = controller.documents;
    [controller removeDocument:(NSDocument *)first];
    if (snapshot.count != 2 || controller.documents.count != 1 ||
        controller.currentDocument != (NSDocument *)second)
        return 3;
    [controller removeDocument:(NSDocument *)second];
    [controller removeDocument:(NSDocument *)second];
    if (controller.documents.count != 0 || controller.currentDocument != nil)
        return 4;

    if ([NSDocumentController sharedDocumentController] !=
        [NSDocumentController sharedDocumentController])
        return 5;
    ReviewCallbackProbe *review = [[ReviewCallbackProbe alloc] init];
    if (![controller reviewUnsavedDocumentsWithAlertTitle:@"Review"
        cancellable:YES delegate:review
        didReviewAllSelector:@selector(controller:reviewed:contextInfo:)
        contextInfo:NULL] || !review.called || !review.reviewed)
        return 7;
    return 0;
}
