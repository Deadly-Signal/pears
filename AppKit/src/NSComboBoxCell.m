// SPDX-License-Identifier: MIT
#import <AppKit/NSComboBoxCell.h>
#import <AppKit/NSButtonCell.h>
#import <AppKit/NSGraphics.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <math.h>

@interface NSObject (PearsComboBoxCellDataSource)
- (NSInteger)numberOfItemsInComboBoxCell:(id)cell;
- (id)comboBoxCell:(id)cell objectValueForItemAtIndex:(NSInteger)index;
@end

static char PearsComboBoxCellStateKey;

static NSMutableDictionary *PearsComboBoxCellState(NSComboBoxCell *cell)
{
    NSMutableDictionary *state = objc_getAssociatedObject(cell,
                                                           &PearsComboBoxCellStateKey);
    if (state == nil) {
        state = [NSMutableDictionary dictionary];
        state[@"items"] = [NSMutableArray array];
        state[@"selected"] = @(-1);
        objc_setAssociatedObject(cell, &PearsComboBoxCellStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

@implementation NSComboBoxCell

- (instancetype)init { return [self initTextCell:@""]; }
- (instancetype)initTextCell:(NSString *)string
{
    self = [super initTextCell:string];
    if (self != nil) {
        _cbcFlags.visibleItems = 5;
        _cbcFlags.buttonBordered = 1;
        _buttonCell = [[NSButtonCell alloc] initTextCell:@""];
        _buttonCell.bordered = YES;
        (void)PearsComboBoxCellState(self);
    }
    return self;
}
- (id)delegate { return _delegate; }
- (void)setDelegate:(id)value { _delegate = value; }
- (id)dataSource { return _dataSource; }
- (void)setDataSource:(id)value { _dataSource = value; [self noteNumberOfItemsChanged]; }
- (signed char)usesDataSource { return _cbcFlags.usesDataSource; }
- (void)setUsesDataSource:(signed char)value
{
    _cbcFlags.usesDataSource = value != 0;
    [self noteNumberOfItemsChanged];
}
- (signed char)completes { return _cbcFlags.completes; }
- (void)setCompletes:(signed char)value { _cbcFlags.completes = value != 0; }
- (signed char)hasVerticalScroller
{
    return [PearsComboBoxCellState(self)[@"hasVerticalScroller"] boolValue];
}
- (void)setHasVerticalScroller:(signed char)value
{
    PearsComboBoxCellState(self)[@"hasVerticalScroller"] = @(value != 0);
    if ([(id)_scrollView respondsToSelector:@selector(setHasVerticalScroller:)])
        ((void (*)(id, SEL, BOOL))objc_msgSend)(_scrollView,
            @selector(setHasVerticalScroller:), value != 0);
}
- (NSSize)intercellSpacing
{
    NSValue *value = PearsComboBoxCellState(self)[@"intercellSpacing"];
    return value != nil ? value.sizeValue : NSMakeSize(3.0, 2.0);
}
- (void)setIntercellSpacing:(NSSize)value
{
    value.width = MAX(0.0, value.width);
    value.height = MAX(0.0, value.height);
    PearsComboBoxCellState(self)[@"intercellSpacing"] = [NSValue valueWithSize:value];
    if ([(id)_tableView respondsToSelector:@selector(setIntercellSpacing:)])
        ((void (*)(id, SEL, NSSize))objc_msgSend)(_tableView,
            @selector(setIntercellSpacing:), value);
    [self noteNumberOfItemsChanged];
}
- (double)itemHeight
{
    id value = PearsComboBoxCellState(self)[@"itemHeight"];
    return value == nil ? 16.0 : MAX(0.0, [value doubleValue]);
}
- (void)setItemHeight:(double)value
{
    PearsComboBoxCellState(self)[@"itemHeight"] =
        @(isfinite(value) ? MAX(0.0, value) : 16.0);
    if ([(id)_tableView respondsToSelector:@selector(setRowHeight:)])
        ((void (*)(id, SEL, double))objc_msgSend)(_tableView,
            @selector(setRowHeight:), self.itemHeight);
    [self noteNumberOfItemsChanged];
}
- (signed char)isButtonBordered { return _cbcFlags.buttonBordered; }
- (signed char)buttonBordered { return self.isButtonBordered; }
- (void)setButtonBordered:(signed char)value
{
    _cbcFlags.buttonBordered = value != 0;
    _buttonCell.bordered = value != 0;
}
- (NSInteger)numberOfItems
{
    if (_cbcFlags.usesDataSource &&
        [_dataSource respondsToSelector:@selector(numberOfItemsInComboBoxCell:)])
        return MAX(0, (NSInteger)[_dataSource numberOfItemsInComboBoxCell:self]);
    return (NSInteger)[PearsComboBoxCellState(self)[@"items"] count];
}
- (NSInteger)numberOfVisibleItems { return _cbcFlags.visibleItems; }
- (void)setNumberOfVisibleItems:(NSInteger)value
{
    _cbcFlags.visibleItems = (unsigned int)MIN(65535, MAX(0, value));
}
- (NSArray *)objectValues
{
    if (!_cbcFlags.usesDataSource)
        return [PearsComboBoxCellState(self)[@"items"] copy];
    NSMutableArray *items = [NSMutableArray array];
    for (NSInteger index = 0; index < self.numberOfItems; index++) {
        id value = [_dataSource respondsToSelector:
            @selector(comboBoxCell:objectValueForItemAtIndex:)] ?
            [_dataSource comboBoxCell:self objectValueForItemAtIndex:index] : nil;
        [items addObject:value ?: [NSNull null]];
    }
    return items;
}
- (NSInteger)indexOfSelectedItem
{
    return [PearsComboBoxCellState(self)[@"selected"] integerValue];
}
- (id)objectValueOfSelectedItem
{
    NSInteger index = self.indexOfSelectedItem;
    return index >= 0 && index < self.numberOfItems ?
        [self objectValues][(NSUInteger)index] : nil;
}
- (NSString *)completedString:(NSString *)prefix
{
    if (!_cbcFlags.completes || ![prefix isKindOfClass:[NSString class]])
        return prefix;
    id source = _dataSource;
    if (_cbcFlags.usesDataSource &&
        [source respondsToSelector:@selector(comboBoxCell:completedString:)]) {
        id completion = ((id (*)(id, SEL, id, id))objc_msgSend)(source,
            @selector(comboBoxCell:completedString:), self, prefix);
        return [completion isKindOfClass:[NSString class]] ? completion : prefix;
    }
    NSString *candidate = nil;
    for (NSInteger index = 0; index < self.numberOfItems; index++) {
        id item = [self objectValues][(NSUInteger)index];
        if (![item isKindOfClass:[NSString class]] ||
            [(NSString *)item length] < prefix.length ||
            [(NSString *)item rangeOfString:prefix
                        options:(NSAnchoredSearch | NSCaseInsensitiveSearch)].location != 0)
            continue;
        if (candidate == nil) {
            candidate = (NSString *)item;
        } else if ([candidate compare:(NSString *)item options:NSCaseInsensitiveSearch] !=
                   NSOrderedSame) {
            return prefix;
        }
    }
    return candidate ?: prefix;
}
- (void)addItemWithObjectValue:(id)value
{
    if (!_cbcFlags.usesDataSource && value != nil)
        [PearsComboBoxCellState(self)[@"items"] addObject:value];
}
- (void)addItemsWithObjectValues:(NSArray *)values
{
    if (!_cbcFlags.usesDataSource && values != nil)
        [PearsComboBoxCellState(self)[@"items"] addObjectsFromArray:values];
}
- (void)removeAllItems
{
    [PearsComboBoxCellState(self)[@"items"] removeAllObjects];
    PearsComboBoxCellState(self)[@"selected"] = @(-1);
}
- (void)removeItemAtIndex:(NSInteger)index
{
    NSMutableArray *items = PearsComboBoxCellState(self)[@"items"];
    if (index < 0 || index >= (NSInteger)items.count) return;
    [items removeObjectAtIndex:(NSUInteger)index];
    if (self.indexOfSelectedItem == index)
        PearsComboBoxCellState(self)[@"selected"] = @(-1);
    else if (self.indexOfSelectedItem > index)
        PearsComboBoxCellState(self)[@"selected"] = @(self.indexOfSelectedItem - 1);
}
- (void)selectItemAtIndex:(NSInteger)index
{
    if (index < 0 || index >= self.numberOfItems) return;
    PearsComboBoxCellState(self)[@"selected"] = @(index);
    id value = [self objectValues][(NSUInteger)index];
    if (value != [NSNull null]) self.objectValue = value;
}
- (void)noteNumberOfItemsChanged
{
    NSInteger selected = self.indexOfSelectedItem;
    if (selected >= self.numberOfItems)
        PearsComboBoxCellState(self)[@"selected"] = @(-1);
    if ([(id)_tableView respondsToSelector:@selector(reloadData)])
        ((void (*)(id, SEL))objc_msgSend)(_tableView, @selector(reloadData));
}
- (NSRect)titleRectForBounds:(NSRect)bounds
{
    bounds.size.width = MAX(0.0, bounds.size.width - 20.0);
    return [super titleRectForBounds:bounds];
}
- (void)drawWithFrame:(NSRect)frame inView:(id)view
{
    NSRect text = frame;
    text.size.width = MAX(0.0, text.size.width - 20.0);
    [super drawWithFrame:text inView:view];
    NSRect button = NSMakeRect(NSMaxX(frame) - 20.0, frame.origin.y, 20.0,
                               frame.size.height);
    _buttonCell.bordered = self.isButtonBordered;
    [_buttonCell drawWithFrame:button inView:view];
}

@end
