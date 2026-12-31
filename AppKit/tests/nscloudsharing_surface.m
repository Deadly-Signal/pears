// SPDX-License-Identifier: MIT
#import <AppKit/NSCloudSharingPanel.h>
#import <AppKit/NSSharingCollaborationModeRestriction.h>
#import <AppKit/NSPreviewRepresentingActivityItem.h>
#import <AppKit/NSSharingServiceItemProvider.h>
#import <AppKit/NSCloudKitShareProvider.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSCloudSharingPanel *panel = [NSCloudSharingPanel panel];
    panel.primaryMessageTemplate = @"Share %@";
    panel.showsPreview = YES;
    if (![panel.primaryMessageTemplate isEqual:@"Share %@"] || !panel.showsPreview)
        return 1;
    __block long long result = -1;
    [panel beginSheetWithCompletionHandler:^(long long value) { result = value; }];
    if (result != 0)
        return 2;

    NSSharingCollaborationModeRestriction *restriction =
        [[NSSharingCollaborationModeRestriction alloc] initWithDisabledMode:3
            alertTitle:@"Unavailable" alertMessage:@"Not allowed"
            alertDismissButtonTitle:@"OK"];
    if (restriction.disabledMode != 3 ||
        ![restriction.alertTitle isEqual:@"Unavailable"])
        return 3;

    NSPreviewRepresentingActivityItem *preview =
        [[NSPreviewRepresentingActivityItem alloc] initWithItem:@"item"
            title:@"Preview" image:nil icon:nil];
    if (![preview.representedActivityItem isEqual:@"item"] ||
        ![preview.title isEqual:@"Preview"])
        return 4;

    NSSharingServiceItemProvider *itemProvider =
        [[NSSharingServiceItemProvider alloc] initWithPlaceholderItem:@"placeholder"];
    itemProvider.providedItem = @"provided";
    itemProvider.attachmentFileURLs = @[];
    if (![itemProvider.item isEqual:@"provided"] ||
        itemProvider.attachmentFileURLs.count != 0)
        return 5;

    NSCloudKitShareProvider *cloudProvider =
        [[NSCloudKitShareProvider alloc] initWithPreparationHandler:
            ^(void (^completion)(CKShare *, CKContainer *, NSError *)) {
                completion(nil, nil, nil);
            }];
    __block BOOL prepared = NO;
    [cloudProvider prepareShareWithCompletionHandler:^(id share, id container, id error) {
        prepared = share == nil && container == nil && error == nil;
    }];
    if (!prepared)
        return 6;
    return 0;
}
