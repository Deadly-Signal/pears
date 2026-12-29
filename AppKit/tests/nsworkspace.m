// SPDX-License-Identifier: MIT
// Checks singleton and local value APIs; no LaunchServices behavior is implied.
#import <AppKit/NSWorkspace.h>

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
    return 0;
}
