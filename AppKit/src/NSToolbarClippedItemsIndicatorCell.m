// SPDX-License-Identifier: MIT
#import <AppKit/NSToolbarClippedItemsIndicatorCell.h>

@implementation _NSToolbarClippedItemsIndicatorCell
- (NSPoint)_menuLocationForEvent:(id)event inCellFrame:(NSRect)frame ofView:(NSView *)view {
    (void)event;
    (void)view;
    return NSMakePoint(NSMaxX(frame), NSMinY(frame));
}
- (NSInteger)_preferredFocusLocation { return 0; }
@end
