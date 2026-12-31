// SPDX-License-Identifier: MIT
// Cross-link fixture for matrix, form, and browser controls gate behavior.
#import <AppKit/NSBrowser.h>
#import <AppKit/NSBrowserCell.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSForm.h>
#import <AppKit/NSFormCell.h>
#import <AppKit/NSMatrix.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSString.h>

@interface ControlsGateBrowserDelegate : NSObject <NSBrowserDelegate>
@property NSInteger rowCallbacks;
@property NSInteger childCallbacks;
@property NSInteger selectedCallbacks;
@end

@implementation ControlsGateBrowserDelegate
- (long long)browser:(NSBrowser *)browser numberOfRowsInColumn:(long long)column
{
    (void)browser;
    self.rowCallbacks++;
    return column < 2 ? 2 : 0;
}
- (id)browser:(NSBrowser *)browser child:(long long)index ofItem:(id)item
{
    (void)browser;
    (void)item;
    self.childCallbacks++;
    return [NSString stringWithFormat:@"node%ld", (long)index];
}
- (BOOL)browser:(NSBrowser *)browser isLeafItem:(id)item
{
    (void)browser;
    return [item isEqual:@"node1"];
}
- (void)browser:(NSBrowser *)browser selectRow:(long long)row inColumn:(long long)column
{
    (void)browser;
    (void)row;
    (void)column;
    self.selectedCallbacks++;
}
@end

int main(void)
{
    NSMatrix *matrix = [[NSMatrix alloc]
        initWithFrame:NSMakeRect(0, 0, 120, 60) mode:NSListModeMatrix
        cellClass:[NSCell class] numberOfRows:2 numberOfColumns:2];
    if (matrix == nil) return 1;
    [matrix setCellSize:NSMakeSize(55, 25)];
    [matrix setIntercellSpacing:NSMakeSize(5, 5)];
    [matrix selectCellAtRow:0 column:0];
    [matrix moveRight:nil];
    if (matrix.selectedRow != 0 || matrix.selectedColumn != 1) return 2;
    [matrix setSelectionFrom:0 to:2 anchor:2 highlight:YES];
    if (matrix.selectedCells.count != 3 || matrix.selectedRow != 1) return 3;
    if (![matrix getRow:NULL column:NULL forPoint:NSMakePoint(60, 30)]) return 4;

    NSForm *form = [[NSForm alloc] initWithFrame:NSMakeRect(0, 0, 180, 70)];
    NSCell *first = [form addEntry:@"Name"];
    [form insertEntry:@"Email" atIndex:1];
    [form setTitle:@"Address" ofEntry:0];
    [form setTitleAlignment:2];
    if (first == nil || form.numberOfRows != 2 ||
        ![first.title isEqual:@"Address"] || form.titleAlignment != 2) return 5;
    [form removeEntryAtIndex:1];
    if (form.numberOfRows != 1) return 6;

    NSBrowser *browser = [[NSBrowser alloc]
        initWithFrame:NSMakeRect(0, 0, 240, 100)];
    ControlsGateBrowserDelegate *delegate = [[ControlsGateBrowserDelegate alloc] init];
    browser.delegate = delegate;
    [browser addColumnForItem:nil];
    NSMatrix *column = [browser matrixInColumn:0];
    if (column.numberOfRows != 2 || delegate.childCallbacks != 2) return 7;
    [browser selectRow:0 inColumn:0];
    if (browser.lastColumn != 1 || delegate.selectedCallbacks != 1 ||
        ![browser.path isEqual:@"node0"]) return 8;
    if (![browser setPath:@"node1"] || [browser selectedRowInColumn:0] != 1)
        return 9;
    NSEvent *down = [NSEvent keyEventWithType:NSEventTypeKeyDown
        location:NSZeroPoint modifierFlags:0 timestamp:0 windowNumber:0
        context:nil characters:@"\uf701" charactersIgnoringModifiers:@"\uf701"
        isARepeat:NO keyCode:125];
    [browser keyDown:down];
    if ([browser selectedRowInColumn:0] != 1) return 10;
    return 0;
}
