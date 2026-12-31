// SPDX-License-Identifier: MIT
#import <AppKit/NSWindowTabGroup.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSWindowTabGroup *group = [[NSWindowTabGroup alloc] initWithTabbingIdentifier:@"group"];
    if (![group.identifier isEqualToString:@"group"] || group.windows.count != 0)
        return 1;
    group.tabBarEnabled = YES;
    group.shouldShowTabBarWithOneItem = YES;
    if (!group.isTabBarVisible)
        return 2;
    return 0;
}
