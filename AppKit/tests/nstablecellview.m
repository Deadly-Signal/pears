// SPDX-License-Identifier: MIT
// Cross-link table-cell state and geometry; row rendering is not claimed.
#import <AppKit/NSTableCellView.h>

int main(void)
{
    NSTableCellView *cell =
        [[NSTableCellView alloc] initWithFrame:NSMakeRect(0, 0, 160, 32)];
    NSTextField *title =
        [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 30, 10)];
    NSImageView *icon =
        [[NSImageView alloc] initWithFrame:NSMakeRect(0, 0, 24, 24)];
    id row = [[NSObject alloc] init];
    cell.textField = title;
    cell.imageView = icon;
    cell.objectValue = row;
    cell.backgroundStyle = 2;
    cell.rowSizeStyle = 1;
    [cell _setIsGroupRow:YES isSourceList:NO followsKeyState:YES];
    [cell layout];
    [cell setFrameOrigin:NSMakePoint(4, 6)];
    [cell setFrameSize:NSMakeSize(180, 36)];
    id replacement = @"updated row";
    cell.objectValue = replacement;
    return cell.frame.origin.x == 4.0 && cell.frame.origin.y == 6.0 &&
           cell.frame.size.width == 180.0 && cell.frame.size.height == 36.0 &&
           cell.objectValue == replacement &&
           title.objectValue == replacement && cell.backgroundStyle == 2 &&
           cell.rowSizeStyle == 1 && title.frame.origin.x > icon.frame.size.width &&
           title.frame.size.width > 0 && cell.draggingImageComponents.count == 0
        ? 0 : 1;
}
