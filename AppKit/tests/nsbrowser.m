// SPDX-License-Identifier: MIT
// Covers NSBrowser stored layout state and path/selection policy, not columns.
#import <AppKit/NSBrowser.h>

int main(void)
{
    NSBrowser *browser = [[NSBrowser alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 400.0, 240.0)];
    browser.pathSeparator = @":";
    if (![browser setPath:@"root:child:leaf"] ||
        ![browser.path isEqualToString:@"root:child:leaf"] ||
        browser.lastColumn != 2)
        return 1;
    browser.maxVisibleColumns = 2;
    [browser addColumn];
    [browser addColumnForItem:@"leaf"];
    if (browser.numberOfVisibleColumns != 2 || browser.lastVisibleColumn != 1)
        return 2;
    browser.minColumnWidth = 100.2;
    browser.rowHeight = 22.5;
    browser.allowsMultipleSelection = YES;
    browser.allowsEmptySelection = YES;
    browser.titled = NO;
    browser.hasHorizontalScroller = NO;
    browser.reusesColumns = NO;
    if (browser.minColumnWidth != 101.0 || browser.rowHeight != 22.5 ||
        !browser.allowsMultipleSelection || !browser.allowsEmptySelection ||
        browser.titleHeight != 0.0 || browser.hasHorizontalScroller ||
        browser.reusesColumns || browser.selectedCells.count != 0)
        return 3;
    browser.selectionIndexPaths = @[];
    return browser.selectionIndexPaths.count == 0 &&
        [browser matrixInColumn:0] == nil ? 0 : 4;
}
