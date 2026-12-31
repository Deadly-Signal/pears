// SPDX-License-Identifier: MIT
// Checks singleton and local value APIs; no LaunchServices behavior is implied.
#import <AppKit/NSWorkspace.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSError.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

@interface WorkspaceTestContentType : NSObject
@property (nonatomic, copy) NSString *identifier;
@end

@implementation WorkspaceTestContentType
@end

static NSUInteger notificationCount;
static NSString *lastNotificationName;

static void recordNotification(NSNotification *notification)
{
    notificationCount++;
    lastNotificationName = notification.name;
}

int main(void)
{
    NSWorkspace *first = [NSWorkspace sharedWorkspace];
    NSWorkspace *second = [NSWorkspace sharedWorkspace];
    if (first != second || first.notificationCenter == nil ||
        first.notificationCenter != second.notificationCenter ||
        first.notificationCenter != [first notificationCenter])
        return 1;
    if (first.fileLabels.count != 8 || first.fileLabelColors.count != 8)
        return 2;
    if (first.isVoiceOverEnabled || first.isSwitchControlEnabled ||
        first.accessibilityDisplayShouldReduceMotion ||
        first.accessibilityDisplayShouldInvertColors)
        return 3;
    if ([first openURL:nil] ||
        [first openURL:(NSURL *)(id)@42] ||
        [first openURL:[NSURL URLWithString:@"relative/path"]] ||
        [first openFile:nil] ||
        [first openFile:@""] ||
        [first openFile:@"relative/path"] ||
        [first openFile:(NSString *)(id)@42] ||
        first.frontmostApplication != nil ||
        first.menuBarOwningApplication != nil ||
        first.runningApplications == nil ||
        first.runningApplications != [first runningApplications] ||
        first.runningApplications.count != 0 ||
         [first URLsForApplicationsToOpenURL:nil].count != 0 ||
         [first URLForApplicationToOpenURL:nil] != nil ||
         [first URLForApplicationToOpenURL:
             [NSURL URLWithString:@"relative/path"]] != nil ||
         [first URLsForApplicationsToOpenURL:
             [NSURL URLWithString:@"relative/path"]].count != 0 ||
        [first URLsForApplicationsToOpenContentType:nil].count != 0 ||
        [first URLsForApplicationsToOpenContentType:@42].count != 0 ||
        [first fullPathForApplication:nil] != nil ||
        [first fullPathForApplication:@""] != nil ||
        [first fullPathForApplication:(NSString *)(id)@42] != nil ||
        [first fullPathForApplication:@"not/an/application"] != nil)
        return 4;
    NSError *batchOpenError = nil;
    if ([first openURLs:nil withApplicationAtURL:nil options:0
            configuration:nil error:&batchOpenError] != nil ||
        batchOpenError == nil ||
        batchOpenError.domain == nil ||
        [first openURLs:@[(NSURL *)(id)@42] withApplicationAtURL:nil options:0
            configuration:nil error:&batchOpenError] != nil ||
        batchOpenError == nil ||
        [first openURLs:@[[NSURL URLWithString:@"relative/path"]]
            withApplicationAtURL:nil options:0 configuration:nil
            error:&batchOpenError] != nil ||
        batchOpenError == nil ||
        [first openURLs:@[] withApplicationAtURL:
            [NSURL URLWithString:@"relative/application"] options:0
            configuration:nil error:&batchOpenError] != nil ||
        batchOpenError == nil)
        return 14;
    WorkspaceTestContentType *plainText =
        [[WorkspaceTestContentType alloc] init];
    plainText.identifier = @"public.plain-text";
    NSURL *defaultPlainText =
        [first URLForApplicationToOpenContentType:plainText];
    if (defaultPlainText != nil &&
        ![defaultPlainText isKindOfClass:[NSURL class]])
        return 9;
    if ([first URLsForApplicationsToOpenContentType:plainText] == nil ||
        [first URLsForApplicationsToOpenContentType:@"public.plain-text"] ==
            nil)
        return 10;
    NSString *textEditorPath =
        [first fullPathForApplication:@"com.apple.TextEdit"];
    if (textEditorPath != nil &&
        (![textEditorPath isKindOfClass:[NSString class]] ||
         ![textEditorPath hasPrefix:@"/"]))
        return 12;
    __block NSError *openError = nil;
    [first openURL:nil configuration:nil completionHandler:^(
        NSRunningApplication *application, NSError *error) {
        if (application != nil)
            openError = [NSError errorWithDomain:@"fixture" code:99
                                            userInfo:@{}];
        else
            openError = error;
    }];
    if (openError == nil || openError.code == 0)
        return 7;
    __block NSError *invalidURLCompletionError = nil;
    [first openURL:[NSURL URLWithString:@"relative/path"] configuration:nil
        completionHandler:^(NSRunningApplication *application, NSError *error) {
            if (application != nil)
                invalidURLCompletionError = [NSError
                    errorWithDomain:@"fixture" code:98 userInfo:@{}];
            else
                invalidURLCompletionError = error;
        }];
    if (![invalidURLCompletionError.domain
            isEqualToString:@"NSOSStatusErrorDomain"] ||
        invalidURLCompletionError.code == 0)
        return 11;
    if ([first iconForFile:@"relative/file"] != nil ||
        [first iconForFile:@""] != nil)
        return 8;
    if ([first selectFile:@"relative/file" inFileViewerRootedAtPath:@"/"] ||
        [first selectFile:@"/fixture/item"
            inFileViewerRootedAtPath:@"relative/root"] ||
        [first selectFile:nil inFileViewerRootedAtPath:nil] ||
        [first selectFile:(NSString *)(id)@42
            inFileViewerRootedAtPath:@"/"] ||
        [first selectFile:nil inFileViewerRootedAtPath:(NSString *)(id)@42])
        return 13;
    NSError *recycleError = nil;
    if ([first recycleURLs:nil resultingURLs:NULL error:&recycleError] != nil ||
        recycleError == nil)
        return 15;

    id observer = [first.notificationCenter addObserverForName:nil
        object:first queue:nil usingBlock:^(NSNotification *notification) {
            recordNotification(notification);
        }];
    [first noteFileSystemChanged];
    [first noteFileSystemChanged:nil];
    [first noteFileSystemChanged:@""];
    [first noteFileSystemChanged:(NSString *)(id)@42];
    [first noteFileSystemChanged:@"/fixture/item"];
    if (notificationCount != 0) {
        [first.notificationCenter removeObserver:observer];
        return 5;
    }
    [first noteUserDefaultsChanged];
    [first.notificationCenter removeObserver:observer];
    if (notificationCount != 0 || lastNotificationName != nil)
        return 6;
    return 0;
}
