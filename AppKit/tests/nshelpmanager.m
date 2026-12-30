// SPDX-License-Identifier: MIT
#import <AppKit/NSHelpManager.h>
#import <assert.h>

int main(void)
{
    NSHelpManager *manager = [NSHelpManager sharedHelpManager];
    assert(manager != nil);
    assert(manager == [NSHelpManager sharedHelpManager]);

    [NSHelpManager setContextHelpModeActive:NO];
    assert(![NSHelpManager isContextHelpModeActive]);
    [NSHelpManager setContextHelpModeActive:YES];
    assert([NSHelpManager isContextHelpModeActive]);
    [NSHelpManager setContextHelpModeActive:NO];
    assert(![NSHelpManager isContextHelpModeActive]);

    (void)[manager registerHelpBook];
    [manager showHelp:nil];
    [manager openHelpAnchor:nil inBook:nil];
    [manager openHelpAnchor:@"" inBook:@"sample"];
    [manager openHelpAnchor:@"topic" inBook:@"sample"];
    return 0;
}
