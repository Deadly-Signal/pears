// SPDX-License-Identifier: MIT
// Runtime-registry and bundle document declaration behavior checks.
#import <AppKit/NSWorkspace.h>
#import <AppKit/NSRunningApplication.h>
#import <AppKit/NSDocumentController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#import <unistd.h>

int main(void)
{
    NSWorkspace *workspace = [NSWorkspace sharedWorkspace];
    NSArray *empty = workspace.runningApplications;
    if (empty == nil || [workspace openFile:nil withApplication:nil] ||
        [workspace openFile:@"relative.txt" withApplication:@"org.example.Editor"])
        return 1;
    NSRunningApplication *current =
        [NSRunningApplication runningApplicationWithProcessIdentifier:
            (int)getpid()];
    if (current == nil || current.processIdentifier != (int)getpid() ||
        current.isTerminated || !current.isFinishedLaunching)
        return 3;
    if ([NSRunningApplication runningApplicationWithProcessIdentifier:0] != nil ||
        [NSRunningApplication runningApplicationWithBundleIdentifier:nil] != nil ||
        [NSRunningApplication runningApplicationsWithBundleIdentifier:nil].count != 0 ||
        [NSRunningApplication runningApplicationWithURL:nil] != nil ||
        (current.executableURL != nil &&
            ![current.executableURL isKindOfClass:[NSURL class]]))
        return 4;

    NSDocumentController *controller = [[NSDocumentController alloc] init];
    if (controller.documentClassNames == nil ||
        [controller fileExtensionsFromType:@"org.pearos.batch-text"] == nil ||
        [controller displayNameForType:@"org.pearos.batch-text"] == nil ||
        [controller typeFromFileExtension:@"no-such-pearos-type"] != nil)
        return 2;
    return 0;
}
