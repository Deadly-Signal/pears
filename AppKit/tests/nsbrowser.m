// SPDX-License-Identifier: MIT
// Covers NSBrowser options plus delegate-backed column and selection state.
#import <AppKit/NSBrowser.h>
#import <AppKit/NSBrowserCell.h>
#import <AppKit/NSCell.h>
#import <Foundation/NSNumber.h>
#include <math.h>

@interface BrowserDelegate : NSObject <NSBrowserDelegate>
@property (nonatomic) BOOL invalidColumnOne;
@property (nonatomic) long long rowCount;
@property (nonatomic) long long notifiedRow;
@property (nonatomic) long long notifiedColumn;
@property (nonatomic) long long displayedRow;
@property (nonatomic) long long displayedColumn;
@property (nonatomic) long long displayCount;
@property (nonatomic) double proposedColumnWidth;
@property (nonatomic) long long widthColumn;
@property (nonatomic) long long widthQueryCount;
@property (nonatomic) BOOL reloadDuringCount;
@property (nonatomic) BOOL leafAnswer;
@property (nonatomic) long long leafQueryCount;
@property (nonatomic) NSString *columnTitle;
@property (nonatomic, weak) NSBrowser *browser;
@end

@implementation BrowserDelegate
- (long long)browser:(NSBrowser *)browser numberOfRowsInColumn:(long long)column
{
    if (self.reloadDuringCount)
        [browser reloadColumn:column];
    return self.rowCount > 0 ? self.rowCount : (column == 0 ? 3 : 2);
}
- (id)browser:(NSBrowser *)browser child:(long long)index ofItem:(id)item
{
    (void)browser;
    (void)item;
    return [NSString stringWithFormat:@"item-%lld", index];
}
- (BOOL)browser:(NSBrowser *)browser isLeafItem:(id)item
{
    (void)browser;
    (void)item;
    self.leafQueryCount++;
    return self.leafAnswer;
}
- (BOOL)browser:(NSBrowser *)browser shouldSelectRow:(long long)row inColumn:(long long)column
{
    (void)browser;
    return column != 0 || row != 1;
}
- (BOOL)browser:(NSBrowser *)browser isColumnValid:(long long)column
{
    (void)browser;
    return !(self.invalidColumnOne && column == 1);
}
- (double)browser:(NSBrowser *)browser columnWidthForColumn:(long long)column
{
    (void)browser;
    self.widthColumn = column;
    self.widthQueryCount++;
    return self.proposedColumnWidth;
}
- (void)browser:(NSBrowser *)browser selectRow:(long long)row inColumn:(long long)column
{
    (void)browser;
    self.notifiedRow = row;
    self.notifiedColumn = column;
}
- (void)browser:(NSBrowser *)browser willDisplayCell:(id)cell atRow:(long long)row column:(long long)column
{
    (void)browser;
    (void)cell;
    self.displayedRow = row;
    self.displayedColumn = column;
    self.displayCount++;
}
- (NSString *)browser:(NSBrowser *)browser titleOfColumn:(long long)column
{
    (void)browser;
    return [NSString stringWithFormat:@"%@-%lld", self.columnTitle, column];
}
@end

@interface BrowserCountOnlyDelegate : NSObject <NSBrowserDelegate>
@property (nonatomic) long long rowCount;
@property (nonatomic) long long queriedColumn;
@end

@implementation BrowserCountOnlyDelegate
- (long long)browser:(NSBrowser *)browser numberOfRowsInColumn:(long long)column
{
    (void)browser;
    self.queriedColumn = column;
    return self.rowCount;
}
@end

int main(void)
{
    NSBrowser *browser = [[NSBrowser alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 400.0, 240.0)];
    if ([NSBrowser cellClass] != [NSBrowserCell class])
        return 25;
    [browser setCellClass:[NSCell class]];
    if (browser.cellPrototype != nil)
        return 26;
    [browser setCellClass:[NSBrowserCell class]];
    if (![browser.cellPrototype isKindOfClass:[NSBrowserCell class]])
        return 27;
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
    browser.separatesColumns = YES;
    if (browser.minColumnWidth != 101.0 || browser.rowHeight != 22.5 ||
        !browser.allowsMultipleSelection || !browser.allowsEmptySelection ||
        browser.titleHeight != 0.0 || browser.hasHorizontalScroller ||
        browser.reusesColumns || !browser.separatesColumns ||
        browser.selectedCells.count != 0)
        return 3;
    browser.separatesColumns = NO;
    browser.titled = YES;
    if (browser.separatesColumns || !browser.isTitled ||
        browser.titleHeight != 18.0)
        return 23;
    browser.selectionIndexPaths = @[];
    BrowserDelegate *delegate = [[BrowserDelegate alloc] init];
    delegate.browser = browser;
    delegate.notifiedRow = -1;
    delegate.notifiedColumn = -1;
    browser.delegate = delegate;
    delegate.proposedColumnWidth = 145.5;
    [browser addColumnForItem:nil];
    if ([browser numberOfRowsInColumn:0] != 3 ||
        ![[browser itemAtRow:2 inColumn:0] isEqualToString:@"item-2"])
        return 4;
    delegate.leafAnswer = NO;
    if ([browser isLeafItem:@"item-2"] || delegate.leafQueryCount != 1)
        return 28;
    delegate.leafAnswer = YES;
    if (![browser isLeafItem:@"item-2"] || delegate.leafQueryCount != 2)
        return 29;
    BrowserCountOnlyDelegate *countOnly = [[BrowserCountOnlyDelegate alloc] init];
    countOnly.rowCount = 4;
    browser.delegate = countOnly;
    if ([browser isLeafItem:@"item-2"] || countOnly.queriedColumn != 1)
        return 30;
    countOnly.rowCount = 0;
    if (![browser isLeafItem:@"item-2"])
        return 31;
    countOnly.rowCount = -1;
    if (![browser isLeafItem:@"item-2"])
        return 33;
    browser.delegate = delegate;
    if ([browser columnWidthForColumn:0] != 145.5 ||
        delegate.widthColumn != 0 || delegate.widthQueryCount != 1)
        return 25;
    delegate.proposedColumnWidth = NAN;
    if ([browser columnWidthForColumn:0] != 101.0)
        return 26;
    delegate.proposedColumnWidth = 40.0;
    if ([browser columnWidthForColumn:0] != 101.0)
        return 27;
    delegate.reloadDuringCount = YES;
    [browser reloadColumn:0];
    delegate.reloadDuringCount = NO;
    if ([browser numberOfRowsInColumn:0] != 3)
        return 25;
    delegate.displayedRow = -1;
    delegate.displayedColumn = -1;
    if (![[browser preparedCellAtRow:2 inColumn:0] isEqualToString:@"item-2"] ||
        delegate.displayedRow != 2 || delegate.displayedColumn != 0 ||
        delegate.displayCount != 1 ||
        [browser preparedCellAtRow:3 inColumn:0] != nil ||
        delegate.displayCount != 1)
        return 24;
    [browser addColumnForItem:@"item-2"];
    [browser selectRow:1 inColumn:0];
    if ([browser selectedRowInColumn:0] != -1)
        return 5;
    [browser selectRow:2 inColumn:0];
    if ([browser selectedRowInColumn:0] != 2 ||
        browser.selectedColumn != 0 ||
        ![browser.selectedCell isEqual:@"item-2"] ||
        delegate.notifiedRow != 2 || delegate.notifiedColumn != 0)
        return 6;
    [browser selectRow:1 inColumn:1];
    if (browser.numberOfVisibleColumns != 2 ||
        [browser selectedRowInColumn:1] != 1 ||
        [browser matrixInColumn:0] != nil)
        return 7;
    if (![[browser pathToColumn:1] isEqualToString:@"item-2:item-1"] ||
        [browser pathToColumn:2] != nil)
        return 15;
    if ([browser pathToColumn:LLONG_MAX] != nil ||
        [browser pathToColumn:-1] != nil)
        return 32;
    [browser setTitle:@"Root" ofColumn:0];
    if (![[browser titleOfColumn:0] isEqualToString:@"Root"] ||
        [browser titleOfColumn:1] != nil ||
        [browser columnWidthForColumnContentWidth:20.0] != 101.0)
        return 8;
    delegate.columnTitle = @"Delegate";
    if (![[browser titleOfColumn:1] isEqualToString:@"Delegate-1"])
        return 34;
    browser.previewColumn = 1;
    if (browser.previewColumn != 1)
        return 35;
    browser.previewColumn = LLONG_MAX;
    if (browser.previewColumn != -1)
        return 36;
    if ([browser setPath:@"missing:item-1"] ||
        ![browser.path isEqualToString:@"root:child:leaf"] ||
        [browser numberOfRowsInColumn:0] != 3 ||
        [browser selectedRowInColumn:1] != 1)
        return 9;
    if ([browser selectedCellInColumn:1] == nil)
        return 12;
    browser.allowsMultipleSelection = YES;
    browser.selectionIndexPaths = @[@[@2], @[@1], @[@99], @[]];
    if (browser.selectionIndexPaths.count != 2 ||
        browser.selectedCells.count != 2 ||
        [browser selectedRowInColumn:0] != 2)
        return 20;
    NSIndexSet *columnSelections = [browser selectionIndexesInColumn:0];
    if (columnSelections.count != 2 || ![columnSelections containsIndex:1] ||
        ![columnSelections containsIndex:2])
        return 25;
    [browser selectRowIndexes:[NSIndexSet indexSetWithIndexesInRange:
        NSMakeRange(0, 3)] inColumn:0];
    if ([browser selectionIndexesInColumn:0].count != 2 ||
        ![[browser selectionIndexesInColumn:0] containsIndex:0] ||
        ![[browser selectionIndexesInColumn:0] containsIndex:2])
        return 26;
    browser.selectionIndexPath = @[@99];
    if (browser.selectionIndexPaths.count != 0 || browser.selectedCell != nil)
        return 21;
    NSBrowser *scrolled = [[NSBrowser alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 400.0, 240.0)];
    scrolled.maxVisibleColumns = 2;
    for (int index = 0; index < 5; index++)
        [scrolled addColumn];
    [scrolled scrollColumnsRightBy:2];
    if (scrolled.firstVisibleColumn != 2 ||
        scrolled.lastVisibleColumn != 3)
        return 16;
    [scrolled scrollColumnsRightBy:100000];
    if (scrolled.firstVisibleColumn != 3 || scrolled.lastVisibleColumn != 4)
        return 17;
    [scrolled scrollColumnsLeftBy:2];
    if (scrolled.firstVisibleColumn != 1 || scrolled.lastVisibleColumn != 2)
        return 18;
    [scrolled scrollColumnsLeftBy:100000];
    if (scrolled.firstVisibleColumn != 0)
        return 19;
    [browser setWidth:125.2 ofColumn:1];
    if ([browser widthOfColumn:1] != 127.0 ||
        [browser widthOfColumn:99] != 0.0)
        return 13;
    delegate.rowCount = 2;
    browser.selectionIndexPaths = @[@[@1], @[@0]];
    [browser reloadColumn:0];
    if (browser.selectionIndexPaths.count != 2 ||
        browser.selectedCells.count != 2 ||
        ![browser.selectedCells[0] isEqual:@"item-1"] ||
        ![browser.selectedCells[1] isEqual:@"item-0"])
        return 22;
    delegate.rowCount = 1;
    [browser reloadColumn:1];
    if ([browser numberOfRowsInColumn:1] != 1 ||
        [browser selectedRowInColumn:1] != -1 ||
        browser.lastColumn != 0)
        return 14;
    delegate.invalidColumnOne = YES;
    [browser validateVisibleColumns];
    if (browser.numberOfVisibleColumns != 0 ||
        browser.lastColumn != 1 ||
        [browser titleOfColumn:1] != nil)
        return 10;
    return browser.selectionIndexPaths.count == 1 ? 0 : 11;
}
