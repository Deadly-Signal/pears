// SPDX-License-Identifier: MIT
// Covers help resolution, safe service dispatch inputs, and cleanup lifecycle.
#import <AppKit/NSHelpManager.h>
#import <Foundation/NSString.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>

int main(void)
{
    NSHelpManager *manager = [NSHelpManager sharedHelpManager];
    NSObject *object = [[NSObject alloc] init];
    [manager setContextHelp:@"Inline help" forObject:object];
    [manager showHelp:object];
    [manager setHelpAnchor:@"safe-anchor" inBook:@"ExampleBook" forObject:object];
    [manager showHelp:object];
    [manager openHelpAnchor:@"../escape" inBook:@"ExampleBook"];
    [manager openHelpAnchor:@"safe-anchor" inBook:@"../escape"];
    [NSHelpManager setContextHelpModeActive:YES];
    [manager _cleanupHelpForQuit];
    if ([NSHelpManager isContextHelpModeActive] ||
        [manager contextHelpForObject:object] != nil ||
        [manager helpAnchorForObject:object] != nil ||
        [[manager _registeredHelpBookBundles] count] != 0) {
        return 1;
    }
    return 0;
}
