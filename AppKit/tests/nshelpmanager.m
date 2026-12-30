// SPDX-License-Identifier: MIT
// Checks local object help bookkeeping without implying AppleHelp presentation.
#import <AppKit/NSHelpManager.h>
#import <Foundation/NSString.h>
#import <Foundation/NSBundle.h>

int main(void)
{
    NSHelpManager *manager = [NSHelpManager sharedHelpManager];
    if (manager == nil || manager != [NSHelpManager sharedHelpManager])
        return 1;

    NSObject *object = [[NSObject alloc] init];
    if ([manager contextHelpForObject:object] != nil)
        return 2;
    [manager setContextHelp:@"A short help description." forObject:object];
    if (![[manager contextHelpForObject:object]
            isEqualToString:@"A short help description."])
        return 3;
    [manager setContextHelp:nil forObject:object];
    if ([manager contextHelpForObject:object] != nil)
        return 4;

    [manager setContextHelp:@"Temporary help." forObject:object];
    [manager removeContextHelpForObject:object];
    if ([manager contextHelpForObject:object] != nil ||
        [manager contextHelpForObject:nil] != nil)
        return 5;
    [manager setContextHelp:@"Ignored." forObject:nil];
    [manager removeContextHelpForObject:nil];
    if ([manager registerBooksInBundle:nil])
        return 6;
    return 0;
}
