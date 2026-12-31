// SPDX-License-Identifier: MIT
#import <AppKit/NSBrowserColumnViewController.h>
#import <AppKit/NSBrowser.h>
#import <AppKit/NSBrowserCell.h>
#import <AppKit/NSBrowserTableView.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSTableView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSMutableDictionary.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char NSBrowserColumnStateKey;

static NSMutableDictionary *NSBrowserColumnState(NSBrowserColumnViewController *controller,
                                                  BOOL create)
{
    NSMutableDictionary *state = objc_getAssociatedObject(controller, &NSBrowserColumnStateKey);
    if (state == nil && create) {
        state = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(controller, &NSBrowserColumnStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

@implementation NSBrowserColumnViewController

- (id)init
{
    self = [super init];
    if (self != nil) {
        _columnIndex = -1;
        NSBrowserColumnState(self, YES)[@"rowHeight"] = @17.0;
        NSBrowserColumnState(self, YES)[@"drawsBackground"] = @YES;
        NSBrowserColumnState(self, YES)[@"selectionIndexes"] = [NSIndexSet indexSet];
    }
    return self;
}

- (NSBrowser *)browser { return _browser; }
- (void)setBrowser:(NSBrowser *)browser { _browser = browser; [self reloadData]; }
- (long long)columnIndex { return _columnIndex; }
- (void)setColumnIndex:(long long)index { _columnIndex = index; [self reloadData]; }
- (NSViewController *)headerViewController { return _headerViewController; }
- (void)setHeaderViewController:(NSViewController *)controller { _headerViewController = controller; }
- (NSView *)columnView { return _columnView; }
- (void)setColumnView:(NSView *)view { [self setColumnView:view forcingFlippedBehavior:NO]; }
- (void)setColumnView:(NSView *)view forcingFlippedBehavior:(signed char)behavior
{
    (void)behavior;
    if (_columnView == view) return;
    [_columnView removeFromSuperview];
    _columnView = view;
    if (view != nil && self.view != nil && view.superview != self.view)
        [self.view addSubview:view];
}
- (NSMenu *)menu
{
    id value = NSBrowserColumnState(self, NO)[@"menu"];
    return value == [NSNull null] ? nil : value;
}
- (void)setMenu:(NSMenu *)menu { NSBrowserColumnState(self, YES)[@"menu"] = menu ?: (id)[NSNull null]; }
- (signed char)allowsMultipleSelection { return [NSBrowserColumnState(self, NO)[@"multiple"] boolValue]; }
- (void)setAllowsMultipleSelection:(signed char)value { NSBrowserColumnState(self, YES)[@"multiple"] = @(value != 0); }
- (signed char)allowsEmptySelection
{
    id value = NSBrowserColumnState(self, NO)[@"empty"];
    return value == nil ? NO : [value boolValue];
}
- (void)setAllowsEmptySelection:(signed char)value { NSBrowserColumnState(self, YES)[@"empty"] = @(value != 0); }
- (signed char)drawsBackground
{
    id value = NSBrowserColumnState(self, NO)[@"drawsBackground"];
    return value == nil || [value boolValue];
}
- (void)setDrawsBackground:(signed char)value { NSBrowserColumnState(self, YES)[@"drawsBackground"] = @(value != 0); }
- (signed char)allowsTypeSelect { return [NSBrowserColumnState(self, NO)[@"typeSelect"] boolValue]; }
- (void)setAllowsTypeSelect:(signed char)value { NSBrowserColumnState(self, YES)[@"typeSelect"] = @(value != 0); }
- (void)setBackgroundColor:(NSColor *)color { NSBrowserColumnState(self, YES)[@"background"] = color ?: (id)[NSNull null]; }

- (unsigned long long)numberOfRows
{
    if (_browser == nil || _columnIndex < 0) return 0;
    NSInteger count = [_browser numberOfRowsInColumn:_columnIndex];
    return count > 0 ? (unsigned long long)count : 0;
}
- (long long)numberOfChildItems { return (long long)self.numberOfRows; }
- (long long)firstValidRowIndex { return self.numberOfRows == 0 ? -1 : 0; }
- (long long)nextValidRowIndexAfterIndex:(long long)index
{
    long long next = index + 1;
    return next >= 0 && (unsigned long long)next < self.numberOfRows ? next : -1;
}
- (id)childItemAtIndex:(long long)index
{
    return index < 0 ? nil : [_browser itemAtRow:index inColumn:_columnIndex];
}
- (id)objectValueForItem:(id)item
{
    return [item respondsToSelector:@selector(stringValue)] ? [item stringValue] : item;
}
- (id)preparedCellAtRow:(long long)row
{
    if (row < 0 || (unsigned long long)row >= self.numberOfRows) return nil;
    return [_browser preparedCellAtRow:row inColumn:_columnIndex];
}
- (signed char)isLeafItem:(id)item { return [_browser isLeafItem:item]; }
- (signed char)isLeafRow:(long long)row { return [self isLeafItem:[self childItemAtIndex:row]]; }
- (signed char)isExpandableRow:(long long)row { return ![self isLeafRow:row]; }
- (NSIndexSet *)selectionIndexes
{
    id value = NSBrowserColumnState(self, NO)[@"selectionIndexes"];
    return [value isKindOfClass:[NSIndexSet class]] ? value : [NSIndexSet indexSet];
}
- (void)setSelectionIndexes:(NSIndexSet *)indexes
{
    if (![indexes isKindOfClass:[NSIndexSet class]]) indexes = [NSIndexSet indexSet];
    if (!self.allowsMultipleSelection && indexes.count > 1)
        indexes = [NSIndexSet indexSetWithIndex:indexes.firstIndex];
    NSUInteger limit = self.numberOfRows;
    NSMutableIndexSet *valid = [NSMutableIndexSet indexSet];
    [indexes enumerateIndexesUsingBlock:^(NSUInteger idx, BOOL *stop) {
        (void)stop;
        if (idx < limit) [valid addIndex:idx];
    }];
    if (!self.allowsEmptySelection && valid.count == 0 && limit != 0)
        [valid addIndex:0];
    NSBrowserColumnState(self, YES)[@"selectionIndexes"] = [valid copy];
    if (_browser != nil && _columnIndex >= 0)
        [_browser selectRowIndexes:valid inColumn:_columnIndex];
}
- (long long)selectedRow { return (long long)self.selectionIndexes.firstIndex; }
- (NSArray *)selectedItems
{
    NSMutableArray *items = [NSMutableArray array];
    [self.selectionIndexes enumerateIndexesUsingBlock:^(NSUInteger idx, BOOL *stop) {
        (void)stop;
        id item = [self childItemAtIndex:(long long)idx];
        if (item != nil) [items addObject:item];
    }];
    return items;
}
- (void)reloadData
{
    if ([_columnView respondsToSelector:@selector(reloadData)])
        [(NSTableView *)_columnView reloadData];
    [self setSelectionIndexes:[NSIndexSet indexSet]];
}
- (void)reloadDataForRowIndexes:(NSIndexSet *)indexes
{
    (void)indexes;
    [self reloadData];
}
- (void)setRowHeight:(double)height
{
    NSBrowserColumnState(self, YES)[@"rowHeight"] = @(height > 0.0 ? height : 17.0);
    if ([_columnView respondsToSelector:@selector(setRowHeight:)])
        [(NSTableView *)_columnView setRowHeight:height];
}
- (double)rowHeight
{
    id value = NSBrowserColumnState(self, NO)[@"rowHeight"];
    return value == nil ? 17.0 : [value doubleValue];
}
- (NSRect)frameOfRow:(long long)row
{
    return NSMakeRect(0.0, row * self.rowHeight, [self widthThatFits], self.rowHeight);
}
- (long long)rowAtPoint:(NSPoint)point
{
    if (point.y < 0.0 || self.rowHeight <= 0.0) return -1;
    long long row = (long long)(point.y / self.rowHeight);
    return (unsigned long long)row < self.numberOfRows ? row : -1;
}
- (void)setNeedsDisplayInRow:(long long)row
{
    if (row >= 0 && [_columnView respondsToSelector:@selector(setNeedsDisplayInRect:)])
        [_columnView setNeedsDisplayInRect:[self frameOfRow:row]];
}
- (void)noteHeightOfRowsWithIndexesChanged:(NSIndexSet *)indexes
{
    if ([_columnView respondsToSelector:@selector(noteHeightOfRowsWithIndexesChanged:)])
        ((void (*)(id, SEL, id))objc_msgSend)(_columnView,
            @selector(noteHeightOfRowsWithIndexesChanged:), indexes);
}
- (void)scrollRowToCenter:(long long)row
{
    if ([_columnView respondsToSelector:@selector(scrollRowToVisible:)])
        ((void (*)(id, SEL, long long))objc_msgSend)(_columnView,
            @selector(scrollRowToVisible:), row);
}
- (id)currentTypeSelectSearchString
{
    id value = NSBrowserColumnState(self, NO)[@"typeSelectSearch"];
    return [value isKindOfClass:[NSString class]] ? value : @"";
}
- (void)_appendTypeSelectCharacter:(NSString *)characters
{
    if (![characters isKindOfClass:[NSString class]] || characters.length == 0)
        return;
    NSBrowserColumnState(self, YES)[@"typeSelectSearch"] =
        [[self.currentTypeSelectSearchString stringByAppendingString:characters] copy];
}
- (void)_clearTypeSelectSearch
{
    [NSBrowserColumnState(self, YES) removeObjectForKey:@"typeSelectSearch"];
}
- (BOOL)_selectRowMatchingTypeSelectSearch
{
    NSString *search = self.currentTypeSelectSearchString;
    if (search.length == 0 || self.numberOfRows == 0)
        return NO;
    NSUInteger count = (NSUInteger)self.numberOfRows;
    long long selected = self.selectedRow;
    NSUInteger start = selected < 0 ? 0 : ((NSUInteger)selected + 1) % count;
    for (NSUInteger offset = 0; offset < count; offset++) {
        NSUInteger row = (start + offset) % count;
        id value = [self objectValueForItem:[self childItemAtIndex:(long long)row]];
        if ([value isKindOfClass:[NSString class]] &&
            [value rangeOfString:search options:NSCaseInsensitiveSearch].location == 0) {
            [self setSelectionIndexes:[NSIndexSet indexSetWithIndex:row]];
            return YES;
        }
    }
    return NO;
}
- (id)titleOfSelectedRow { return [self objectValueForItem:[self childItemAtIndex:self.selectedRow]]; }
- (signed char)shouldAddColumnForSelection { return self.selectedRow >= 0 && ![self isLeafRow:self.selectedRow]; }
- (double)widthThatFits
{
    if (_columnView != nil) return _columnView.frame.size.width;
    return _browser != nil ? [_browser widthOfColumn:_columnIndex] : 0.0;
}
- (void)sizeToFitWidth:(double)width
{
    if (_columnView != nil) [_columnView setFrameSize:NSMakeSize(width, _columnView.frame.size.height)];
}
- (void)willBeginResizingColumn:(long long)column { (void)column; }
- (void)didEndResizingColumn:(long long)column { (void)column; }
- (void)didChangeColumnSize { }
- (id)dragImageForRowsWithIndexes:(NSIndexSet *)indexes withEvent:(id)event offset:(NSPoint *)offset
{
    (void)indexes;
    (void)event;
    if (offset != NULL) *offset = NSZeroPoint;
    // Return no image when the table/browser has no drag-image rendering hook.
    return nil;
}
- (void)editRow:(long long)row withEvent:(id)event select:(signed char)select
{
    (void)event; (void)select;
    if (row >= 0) [_browser selectRow:row inColumn:_columnIndex];
}
@end
