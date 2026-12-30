// SPDX-License-Identifier: MIT
// State and basic row-fill/separator fixture; system materials are not claimed.
#import <AppKit/NSTableRowView.h>
#import <AppKit/NSColor.h>

int main(void)
{
    NSTableRowView *row =
        [[NSTableRowView alloc] initWithFrame:NSMakeRect(0, 0, 300, 28)];
    row.rowViewType = 2;
    row.selected = YES;
    row.emphasized = YES;
    row.groupRowStyle = YES;
    row.previousRowSelected = YES;
    row.gridStyleMask = 0x1f;
    row.indentationForDropOperation = 18.0;
    row.selectionAlpha = 1.5;
    row.selectionHighlightStyle = 2;
    row.targetForDropOperation = YES;
    row.draggingDestinationFeedbackStyle = 1;
    row.nextRowSelected = YES;
    row.highlighted = YES;
    row.backgroundColor = [NSColor redColor];
    row.separatorColor = [NSColor redColor];
    if (row.rowViewType != 2 || !row.isSelected || !row.isEmphasized ||
        !row.isGroupRowStyle || !row.isPreviousRowSelected ||
        row.gridStyleMask != 0xf || row.selectionAlpha != 1.0 ||
        row.selectionHighlightStyle != 2 ||
        row.indentationForDropOperation != 18.0 ||
        !row.isTargetForDropOperation || !row.isNextRowSelected ||
        !row.isHighlighted || row.backgroundColor == nil ||
        row.interiorBackgroundStyle != 1 ||
        row.draggingDestinationFeedbackStyle != 1)
        return 1;
    row.emphasizedForDropOperation = YES;
    row.floating = YES;
    if (!row.emphasizedForDropOperation || !row.isFloating)
        return 6;
    row.groupRowStyle2 = 3;
    if (row.isGroupRowStyle != 3 || row.groupRowStyle2 != 3)
        return 13;
    row.groupRowStyle2 = 0;
    if (row.isGroupRowStyle != 0 || row.groupRowStyle2 != 0)
        return 14;
    NSView *firstColumn = [[NSView alloc]
        initWithFrame:NSMakeRect(0, 0, 40, 28)];
    NSView *secondColumn = [[NSView alloc]
        initWithFrame:NSMakeRect(40, 0, 60, 28)];
    [row setNumberOfColumns:2];
    [row setView:firstColumn atColumn:0];
    [row setView:secondColumn atColumn:1];
    if (row.numberOfColumns != 2 || [row viewAtColumn:0] != firstColumn ||
        [row viewAtColumn:1] != secondColumn ||
        firstColumn.superview != row || secondColumn.superview != row ||
        [row viewAtColumn:-1] != nil || [row viewAtColumn:2] != nil)
        return 7;
    NSView *replacementColumn = [[NSView alloc]
        initWithFrame:NSMakeRect(0, 0, 20, 28)];
    [row setView:replacementColumn atColumn:0];
    if (firstColumn.superview != nil ||
        [row viewAtColumn:0] != replacementColumn)
        return 8;
    [row insertColumnAtIndex:1];
    if (row.numberOfColumns != 3 || [row viewAtColumn:1] != nil ||
        [row viewAtColumn:2] != secondColumn)
        return 9;
    [row moveViewsFromColumn:2 toColumn:0];
    if ([row viewAtColumn:0] != secondColumn ||
        [row viewAtColumn:1] != replacementColumn)
        return 10;
    [row removeViewAtUnknownColumn:secondColumn];
    if (row.numberOfColumns != 2 || secondColumn.superview != nil ||
        [row viewAtColumn:0] != replacementColumn)
        return 11;
    [row removeColumnAtIndex:0];
    if (row.numberOfColumns != 1 || replacementColumn.superview != nil)
        return 12;
    [row setNumberOfColumns:0];
    for (long long column = 0; column < 257; column++) {
        [row setNumberOfColumns:column + 1];
        [row setView:(column == 256 ? secondColumn : nil)
            atColumn:column];
    }
    if (row.numberOfColumns != 257 ||
        [row viewAtColumn:256] != secondColumn ||
        [row viewAtColumn:257] != nil)
        return 15;
    [row setNumberOfColumns:9];
    if (row.numberOfColumns != 9 || [row viewAtColumn:8] != nil)
        return 16;
    [row setNumberOfColumns:257];
    if (row.numberOfColumns != 257 || [row viewAtColumn:256] != nil)
        return 17;
    [row setNumberOfColumns:0];
    [row drawRect:row.bounds];
    row.selectionAlpha = 0.25;
    [row drawSelectionInRect:NSMakeRect(0, 0, 12, 28)];
    [row drawDraggingDestinationFeedbackInRect:
        NSMakeRect(0, 0, 12, 28)];
    row.selectionHighlightStyle = 0;
    [row drawSelectionInRect:row.bounds];
    row.selectionHighlightStyle = 2;
    row.selectionAlpha = 1.0;
    row.selected = NO;
    if (row.selectionAlpha != 0.0 || row.interiorBackgroundStyle != 1)
        return 2;
    row.targetForDropOperation = NO;
    if (row.interiorBackgroundStyle != 0)
        return 3;
    row.selected = YES;
    if (row.selectionAlpha != 1.0)
        return 4;
    [row prepareForReuse];
    return !row.isSelected && !row.isTargetForDropOperation &&
           !row.isPreviousRowSelected && !row.isNextRowSelected &&
           !row.isEmphasized && !row.isHighlighted &&
           row.gridStyleMask == 0xf &&
             row.selectionAlpha == 1.0 ? 0 : 5;
}
