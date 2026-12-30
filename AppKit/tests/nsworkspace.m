// SPDX-License-Identifier: MIT
// Checks singleton and local value APIs; no LaunchServices behavior is implied.
#import <AppKit/NSWorkspace.h>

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
        first.notificationCenter != second.notificationCenter)
        return 1;
    if (first.fileLabels.count != 8 || first.fileLabelColors.count != 8)
        return 2;
    if (first.isVoiceOverEnabled || first.isSwitchControlEnabled ||
        first.accessibilityDisplayShouldReduceMotion ||
        first.accessibilityDisplayShouldInvertColors)
        return 3;
    if ([first openURL:nil] || first.frontmostApplication != nil ||
        first.menuBarOwningApplication != nil ||
        [first URLsForApplicationsToOpenURL:nil].count != 0)
        return 4;

    id observer = [first.notificationCenter addObserverForName:nil
        object:first queue:nil usingBlock:^(NSNotification *notification) {
            recordNotification(notification);
        }];
    [first noteFileSystemChanged];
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
