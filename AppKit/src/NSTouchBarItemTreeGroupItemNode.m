// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarItemTreeNode.h>
#import <AppKit/NSTouchBar.h>
@implementation NSTouchBarItemTreeGroupItemNode
- (NSTouchBar *)touchBarContainingChildNodes { return [(NSGroupTouchBarItem *)self.item groupTouchBar]; }
- (long long)touchBarLayoutDirection { return [(NSGroupTouchBarItem *)self.item groupUserInterfaceLayoutDirection]; }
@end
