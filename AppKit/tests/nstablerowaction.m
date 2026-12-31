// SPDX-License-Identifier: MIT
#import <AppKit/NSTableViewRowAction.h>

int main(void)
{
    __block NSInteger calls = 0;
    NSTableViewRowAction *action = [NSTableViewRowAction
        rowActionWithStyle:NSTableViewRowActionStyleDestructive
        title:@"Remove" allowsFullSwipe:NO
        handler:^(NSTableViewRowAction *sender, NSInteger row) {
            (void)sender;
            if (row == 3)
                calls++;
        }];
    if (action.style != NSTableViewRowActionStyleDestructive ||
        ![action.title isEqualToString:@"Remove"] || action.allowsFullSwipe)
        return 1;
    action.handler(action, 3);
    NSTableViewRowAction *copy = [action copy];
    if (calls != 1 || copy == action ||
        copy.style != action.style || ![copy.title isEqual:action.title] ||
        copy.allowsFullSwipe)
        return 2;
    return 0;
}
