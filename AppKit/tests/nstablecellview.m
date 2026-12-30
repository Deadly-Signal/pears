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
    NSTextField *staleTitle =
        [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 20, 10)];
    staleTitle.objectValue = @"stale";
    NSTextField *replacementTitle =
        [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 20, 10)];
    id row = [[NSObject alloc] init];
    cell.objectValue = row;
    cell.textField = staleTitle;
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
    cell.objectValue = nil;
    BOOL clearsDisplayedValue = title.objectValue == nil;
    cell.objectValue = replacement;
    [title setNeedsDisplay:NO];
    [icon setNeedsDisplay:NO];
    cell.backgroundStyle = 2;
    BOOL unchangedStyleLeavesOutletsClean =
        !title.needsDisplay && !icon.needsDisplay;
    cell.backgroundStyle = 3;
    BOOL changedStyleRedrawsOutlets =
        title.needsDisplay && icon.needsDisplay;
    [title setNeedsDisplay:NO];
    [icon setNeedsDisplay:NO];
    [cell _updateViewsForTintConfiguration];
    BOOL tintRefreshRedrawsCurrentStylingTargets =
        title.needsDisplay && icon.needsDisplay;
    cell.textField = replacementTitle;
    [replacementTitle setNeedsDisplay:NO];
    cell.backgroundStyle = 3;
    BOOL unchangedStyleKeepsReplacementClean = !replacementTitle.needsDisplay;
    cell.backgroundStyle = 4;
    BOOL changedStyleRedrawsReplacement = replacementTitle.needsDisplay;
    NSImageView *lateIcon =
        [[NSImageView alloc] initWithFrame:NSMakeRect(0, 0, 12, 12)];
    cell.imageView = lateIcon;
    [lateIcon setNeedsDisplay:NO];
    BOOL installingOutletDoesNotInventStyleChange = !lateIcon.needsDisplay;
    [lateIcon setNeedsDisplay:NO];
    cell.backgroundStyle = 5;
    BOOL changedStyleRedrawsAllCurrentOutlets =
        replacementTitle.needsDisplay && lateIcon.needsDisplay;
    [cell setFrameSize:NSMakeSize(220, 40)];
    return cell.frame.origin.x == 4.0 && cell.frame.origin.y == 6.0 &&
           cell.frame.size.width == 220.0 && cell.frame.size.height == 40.0 &&
           cell.objectValue == replacement &&
           title.objectValue == replacement &&
           replacementTitle.objectValue == replacement &&
           clearsDisplayedValue && staleTitle.superview == nil &&
            title.superview == nil && cell.backgroundStyle == 5 &&
            unchangedStyleLeavesOutletsClean && changedStyleRedrawsOutlets &&
             unchangedStyleKeepsReplacementClean && changedStyleRedrawsReplacement &&
             tintRefreshRedrawsCurrentStylingTargets &&
            installingOutletDoesNotInventStyleChange &&
            changedStyleRedrawsAllCurrentOutlets &&
            cell.rowSizeStyle == 1 &&
           replacementTitle.frame.origin.x > icon.frame.size.width &&
           replacementTitle.frame.size.width > 0 &&
           replacementTitle.frame.size.height == 40.0 &&
           cell.draggingImageComponents.count == 0
         ? 0 : 1;
}
