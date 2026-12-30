// SPDX-License-Identifier: MIT
// Verify document-controller registration and singleton behavior.
#import <AppKit/NSDocumentController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSURL.h>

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
    return 0;
}
