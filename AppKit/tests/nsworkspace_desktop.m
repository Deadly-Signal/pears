// SPDX-License-Identifier: MIT
// Focused checks for desktop-facing application path and icon input handling.
#import <AppKit/NSWorkspace.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSWorkspace *workspace = [NSWorkspace sharedWorkspace];
    if ([workspace absolutePathForAppBundleWithIdentifier:nil] != nil ||
        [workspace absolutePathForAppBundleWithIdentifier:@""] != nil ||
        [workspace iconForFile:nil] != nil ||
        [workspace iconForFile:@"relative/item"] != nil ||
        [workspace iconForFile:(NSString *)(id)@42] != nil)
        return 1;

    NSString *applicationPath =
        [workspace absolutePathForAppBundleWithIdentifier:
            @"com.apple.TextEdit"];
    if (applicationPath != nil && ![applicationPath hasPrefix:@"/"])
        return 2;
    return 0;
}
