// SPDX-License-Identifier: MIT
#import <AppKit/NSBrowserTableView.h>
#import <Foundation/NSNumber.h>
#import <AppKit/NSBrowser.h>
#import <AppKit/NSBrowserColumnViewController.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSIndexSet.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char NSBrowserTableClickedRowKey;
static char NSBrowserTableClickedColumnKey;

@interface NSBrowserColumnViewController (NSBrowserTypeSelectionPrivate)
- (void)_appendTypeSelectCharacter:(NSString *)characters;
- (void)_clearTypeSelectSearch;
- (BOOL)_selectRowMatchingTypeSelectSearch;
@end

@implementation NSBrowserTableView
- (NSBrowserColumnViewController *)columnController { return _columnController; }
- (void)setColumnController:(NSBrowserColumnViewController *)controller
{
    if (_columnController == controller) return;
    _columnController = controller;
    _isColumnControllerRetained = 0;
    if (controller != nil) controller.columnView = self;
}
- (NSBrowser *)browser { return _columnController.browser; }
- (long long)columnIndex { return _columnController.columnIndex; }
- (void)setShouldSuppressDropHighlight:(signed char)value { _shouldSuppressDropHighlight = value != 0; }
- (signed char)shouldSuppressDropHighlight { return _shouldSuppressDropHighlight; }
- (void)_setUsePrimaryColorForSelection:(signed char)value { _usePrimaryColorForSelection = value != 0; }
- (signed char)selectionShouldUsePrimaryColor { return _usePrimaryColorForSelection; }
- (signed char)_supportsVariableHeightRows { return YES; }
- (signed char)_onlyDragOnContent { return YES; }
- (signed char)_performTypeSelect:(id)select
{
    if (!_columnController.allowsTypeSelect || ![_columnController.browser allowsTypeSelect] ||
        ![select isKindOfClass:[NSString class]] || [select length] == 0)
        return NO;
    [_columnController _appendTypeSelectCharacter:select];
    if ([_columnController _selectRowMatchingTypeSelectSearch])
        return YES;
    [_columnController _clearTypeSelectSearch];
    [_columnController _appendTypeSelectCharacter:select];
    return [_columnController _selectRowMatchingTypeSelectSearch];
}
- (signed char)_sendShouldTrackCell:(id)cell forTableColumn:(id)column row:(long long)row
{
    (void)cell; (void)column;
    id delegate = self.delegate;
    SEL selector = @selector(tableView:shouldTrackCell:forTableColumn:row:);
    if ([delegate respondsToSelector:selector])
        return ((BOOL (*)(id, SEL, id, id, id, NSInteger))objc_msgSend)(
            delegate, selector, self, cell, column, row);
    return YES;
}
- (void)_ivar_setClickedRow:(long long)row clickedColumn:(long long)column
{
    objc_setAssociatedObject(self, &NSBrowserTableClickedRowKey, @(row),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &NSBrowserTableClickedColumnKey, @(column),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)_selectRowsFromArrowKey:(unsigned short)key withEvent:(id)event
{
    (void)event;
    if (key == 126 || key == 125) {
        NSInteger row = self.selectedRow;
        row += key == 126 ? -1 : 1;
        if (row >= 0 && row < self.numberOfRows)
            [self selectRow:row byExtendingSelection:NO];
    }
}
- (void)keyDown:(NSEvent *)event
{
    unsigned short key = event.keyCode;
    if (key == 126 || key == 125) {
        [self _selectRowsFromArrowKey:key withEvent:event];
        return;
    }
    [super keyDown:event];
}
- (void)mouseDown:(id)event
{
    NSPoint point = [self convertPoint:[event locationInWindow] fromView:nil];
    NSInteger row = [self rowAtPoint:point];
    [self _ivar_setClickedRow:row clickedColumn:self.columnIndex];
    [super mouseDown:event];
}
- (void)selectAll:(id)sender
{
    (void)sender;
    NSBrowser *browser = self.browser;
    if (browser.allowsMultipleSelection && self.numberOfRows > 0)
        [self selectRowIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, (NSUInteger)self.numberOfRows)]
          byExtendingSelection:NO];
}
@end
