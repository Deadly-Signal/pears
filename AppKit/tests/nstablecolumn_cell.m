// SPDX-License-Identifier: MIT
#import <AppKit/NSTableColumn.h>
#import <AppKit/NSTableCellView.h>
#import <AppKit/NSTableHeaderCell.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSTextFieldCell.h>

int main(void)
{
    NSTableColumn *column = [[NSTableColumn alloc] initWithIdentifier:@"value"];
    column.minWidth = 24.0;
    column.maxWidth = 96.0;
    column.width = 120.0;
    if (column.width != 96.0)
        return 1;
    column.minWidth = 48.0;
    if (column.width != 96.0)
        return 1;
    column.maxWidth = 40.0;
    if (column.maxWidth != 48.0 || column.width != 48.0)
        return 1;
    column.resizingMask = 2;
    if (column.resizable || column.resizingMask != 2)
        return 1;
    column.resizable = YES;
    if (!column.resizable || column.resizingMask != 3)
        return 1;
    column.title = @"Value";
    NSTableHeaderCell *header = [[NSTableHeaderCell alloc] init];
    column.headerCell = header;
    if (![header.stringValue isEqualToString:@"Value"])
        return 1;

    NSTableCellView *cell =
        [[NSTableCellView alloc] initWithFrame:NSMakeRect(0, 0, 140, 32)];
    NSTextField *text = [[NSTextField alloc] initWithFrame:NSZeroRect];
    NSImageView *image = [[NSImageView alloc] initWithFrame:NSZeroRect];
    id firstValue = @"first";
    cell.textField = text;
    cell.imageView = image;
    cell.objectValue = firstValue;
    if (text.objectValue != firstValue)
        return 1;
    cell.objectValue = nil;
    if (text.objectValue != nil)
        return 1;
    cell.backgroundStyle = 2;
    [text setNeedsDisplay:NO];
    [image setNeedsDisplay:NO];
    [cell viewDidChangeEffectiveAppearance];
    if (!text.needsDisplay || !image.needsDisplay ||
        NSMinX(text.frame) <= NSMaxX(image.frame))
        return 1;
    return 0;
}
