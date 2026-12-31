// SPDX-License-Identifier: MIT
#import <AppKit/NSToolbarFlexibleSpace.h>
#import <AppKit/NSToolbarSpace.h>
#import <AppKit/NSToolbarItemViewerLabelCellPopUpCell.h>
#import <AppKit/NSToolbarItemViewerLabelView.h>
#import <AppKit/NSThemeWidgetCell.h>

int main(void) {
    _NSToolbarItemViewerLabelCellPopUpCell *cell =
        [[_NSToolbarItemViewerLabelCellPopUpCell alloc] initTextCell:@"Toolbar" pullsDown:0];
    cell.state = 1;
    cell.showingRollover = 1;
    if (cell.state != 1 || !cell.showingRollover) return 1;

    _NSToolbarItemViewerLabelView *label =
        [[_NSToolbarItemViewerLabelView alloc] initWithFrame:NSZeroRect text:@"Item"];
    label.state = 2;
    if (label.state != 2) return 2;

    _NSThemeWidgetCell *widget = [[_NSThemeWidgetCell alloc] initTextCell:@""];
    widget.buttonID = 7;
    widget.temporarilyDisabled = YES;
    if (widget.buttonID != 7 || widget.isEnabled) return 3;

    return 0;
}
