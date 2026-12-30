// SPDX-License-Identifier: MIT
// Covers row redraw state, group/floating fallback fills and separator paths.
#import <AppKit/NSTableRowView.h>
#import <AppKit/NSColor.h>

int main(void)
{
    NSTableRowView *row =
        [[NSTableRowView alloc] initWithFrame:NSMakeRect(0, 0, 240, 30)];
    row.gridStyleMask = 0x8;
    row.separatorColor = [NSColor grayColor];
    [row drawRect:row.bounds];

    row.groupRowStyle = 1;
    [row drawBackgroundInRect:row.bounds];
    row.floating = YES;
    [row drawBackgroundInRect:row.bounds];
    row.backgroundColor = [NSColor whiteColor];
    row.selected = YES;
    row.emphasized = NO;
    row.selectionHighlightStyle = 2;
    row.selectionAlpha = 0.6;
    [row drawSelectionInRect:row.bounds];

    row.targetForDropOperation = YES;
    row.emphasizedForDropOperation = YES;
    row.indentationForDropOperation = 12.0;
    row.draggingDestinationFeedbackStyle = 1;
    [row drawDraggingDestinationFeedbackInRect:row.bounds];
    [row prepareForReuse];
    return row.isSelected || row.isFloating || row.isGroupRowStyle ||
           row.isTargetForDropOperation ? 1 : 0;
}
