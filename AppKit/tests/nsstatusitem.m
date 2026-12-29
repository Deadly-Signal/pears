// SPDX-License-Identifier: MIT
// Exercises the in-process status-item model only (no menu or window server).
#import <AppKit/NSStatusItem.h>

int main(void)
{
    NSStatusItem *item = [[NSStatusItem alloc] init];
    item.length = 24.0;
    item.visible = NO;
    item.enabled = NO;
    item.title = nil;
    item.action = NULL;
    if (item.length != 24.0 || item.isVisible || item.isEnabled ||
        item.title != nil || item.action != NULL)
        return 1;

    item.length = -4.0;
    item.visible = YES;
    item.enabled = YES;
    return item.length == 24.0 && item.isVisible && item.isEnabled ? 0 : 2;
}
