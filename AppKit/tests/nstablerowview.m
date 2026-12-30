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
    row.targetForDropOperation = YES;
    row.draggingDestinationFeedbackStyle = 1;
    row.nextRowSelected = YES;
    row.highlighted = YES;
    row.backgroundColor = [NSColor redColor];
    row.separatorColor = [NSColor redColor];
    if (row.rowViewType != 2 || !row.isSelected || !row.isEmphasized ||
        !row.isGroupRowStyle || !row.isPreviousRowSelected ||
        row.gridStyleMask != 0xf || row.selectionAlpha != 1.0 ||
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
    [row drawRect:row.bounds];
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
