// SPDX-License-Identifier: MIT
#import <AppKit/NSWindowRestorationOptions.h>
#import <AppKit/NSWindowRestorationArchivingOptions.h>
#import <AppKit/NSWindowRestorationArchive.h>
#import <AppKit/NSWindowActivationRequestOptions.h>
#import <Foundation/NSArray.h>

int main(void)
{
    NSWindowRestorationOptions *restoration = [[NSWindowRestorationOptions alloc] init];
    restoration.restoreToActiveSpacesOnly = 1;
    NSWindowRestorationOptions *restorationCopy = [restoration copy];
    if (!restorationCopy.restoreToActiveSpacesOnly || restorationCopy == restoration)
        return 1;

    NSWindowRestorationArchivingOptions *archiving =
        [[NSWindowRestorationArchivingOptions alloc] init];
    if ([archiving copy] == archiving)
        return 2;

    NSArray *records = @[@"record"];
    NSWindowRestorationArchive *archive =
        [[NSWindowRestorationArchive alloc] initWithRecords:records];
    __block BOOL restored = NO;
    [NSWindowRestorationArchive restoreArchive:archive options:restoration
        completionHandler:^(NSArray *windows) {
            restored = [windows isEqualToArray:records];
        }];
    if (!restored || ![NSWindowRestorationArchive supportsSecureCoding])
        return 3;

    NSWindowActivationRequestOptions *activation =
        [NSWindowActivationRequestOptions
            windowActivationRequestOptionsWithOrderingMode:2 relativeTo:4];
    activation.becomeKey = 1;
    activation.allowAnimation = 0;
    if (activation.orderingMode != 2 || activation.relativeTo != 4 ||
        !activation.becomeKey || activation.allowAnimation)
        return 4;
    return 0;
}
