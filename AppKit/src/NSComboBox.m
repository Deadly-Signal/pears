// SPDX-License-Identifier: MIT
#import <AppKit/NSComboBox.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSValue.h>
#import <AppKit/NSTableView.h>
#import <math.h>
#import <objc/runtime.h>
#import <objc/message.h>

@interface NSTableView (PearsComboBoxScroll)
- (void)scrollRowToVisible:(NSInteger)row;
@end

NSNotificationName const NSComboBoxSelectionDidChangeNotification =
    @"_NSComboBoxSelectionDidChangeNotification";
NSNotificationName const NSComboBoxSelectionIsChangingNotification =
    @"_NSComboBoxSelectionIsChangingNotification";

static char PearsComboBoxStateKey;
static char PearsComboBoxPopupOwnerKey;
static NSMapTable *PearsComboBoxDelegates;
static void PearsComboBoxDismissPopup(NSComboBox *comboBox);

static NSMapTable *PearsComboBoxDelegateMap(void)
{
    @synchronized ([NSComboBox class]) {
        if (PearsComboBoxDelegates == nil)
            PearsComboBoxDelegates = [NSMapTable weakToWeakObjectsMapTable];
        return PearsComboBoxDelegates;
    }
}

@interface PearsComboBoxPopupTable : NSTableView
@end

@implementation PearsComboBoxPopupTable
- (void)mouseDown:(id)event
{
    [super mouseDown:event];
    NSComboBox *comboBox = objc_getAssociatedObject(self, &PearsComboBoxPopupOwnerKey);
    if (comboBox != nil)
        PearsComboBoxDismissPopup(comboBox);
}

- (void)keyDown:(NSEvent *)event
{
    NSComboBox *comboBox = objc_getAssociatedObject(self, &PearsComboBoxPopupOwnerKey);
    if (comboBox == nil) {
        [super keyDown:event];
        return;
    }
    if (event.keyCode == 126 || event.keyCode == 125) {
        NSInteger direction = event.keyCode == 126 ? -1 : 1;
        NSInteger row = self.selectedRow;
        if (row < 0) row = direction > 0 ? -1 : comboBox.numberOfItems;
        row += direction;
        if (row >= 0 && row < comboBox.numberOfItems)
            [self selectRow:row byExtendingSelection:NO];
        return;
    }
    if (event.keyCode == 36 || event.keyCode == 76 || event.keyCode == 53) {
        if (event.keyCode != 53 && self.selectedRow >= 0)
            [comboBox selectItemAtIndex:self.selectedRow];
        PearsComboBoxDismissPopup(comboBox);
        return;
    }
    [super keyDown:event];
}
@end

static NSMutableDictionary *PearsComboBoxState(NSComboBox *comboBox, BOOL create)
{
    NSMutableDictionary *state = objc_getAssociatedObject(comboBox, &PearsComboBoxStateKey);
    if (state == nil && create) {
        state = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(comboBox, &PearsComboBoxStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

static void PearsComboBoxDismissPopup(NSComboBox *comboBox)
{
    NSMutableDictionary *state = PearsComboBoxState(comboBox, NO);
    if (state == nil || ![state[@"popupVisible"] boolValue])
        return;
    state[@"popupVisible"] = @NO;
    NSWindow *window = state[@"popupWindow"];
    if (window != nil) {
        [window orderOut:nil];
        [window close];
        [state removeObjectForKey:@"popupWindow"];
    } else {
        [(NSView *)state[@"popupTable"] removeFromSuperview];
    }
    [comboBox comboBoxCellWillDismiss:nil];
}

static NSMutableArray *PearsComboBoxItems(NSComboBox *comboBox, BOOL create)
{
    NSMutableDictionary *state = PearsComboBoxState(comboBox, create);
    NSMutableArray *items = state[@"items"];
    if (items == nil && create) {
        items = [NSMutableArray array];
        state[@"items"] = items;
    }
    return items;
}

@implementation NSComboBox

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        PearsComboBoxState(self, YES)[@"selectedIndex"] = @(-1);
    }
    return self;
}

- (signed char)usesDataSource
{
    return [PearsComboBoxState(self, NO)[@"usesDataSource"] boolValue];
}

- (void)setUsesDataSource:(signed char)value
{
    PearsComboBoxState(self, YES)[@"usesDataSource"] = @(value != 0);
    [self noteNumberOfItemsChanged];
}

- (signed char)completes
{
    return [PearsComboBoxState(self, NO)[@"completes"] boolValue];
}

- (void)setCompletes:(signed char)value
{
    PearsComboBoxState(self, YES)[@"completes"] = @(value != 0);
}

- (NSInteger)numberOfVisibleItems
{
    id value = PearsComboBoxState(self, NO)[@"numberOfVisibleItems"];
    return value == nil ? 5 : [value integerValue];
}

- (void)setNumberOfVisibleItems:(NSInteger)value
{
    PearsComboBoxState(self, YES)[@"numberOfVisibleItems"] = @(MAX(0, value));
    [self noteNumberOfItemsChanged];
    [self setNeedsDisplay:YES];
}

- (signed char)hasVerticalScroller
{
    return [PearsComboBoxState(self, NO)[@"hasVerticalScroller"] boolValue];
}

- (void)setHasVerticalScroller:(signed char)value
{
    PearsComboBoxState(self, YES)[@"hasVerticalScroller"] = @(value != 0);
    [self setNeedsDisplay:YES];
}

- (NSSize)intercellSpacing
{
    NSValue *value = PearsComboBoxState(self, NO)[@"intercellSpacing"];
    return value != nil ? value.sizeValue : NSMakeSize(3.0, 2.0);
}

- (void)setIntercellSpacing:(NSSize)value
{
    value.width = MAX(0.0, value.width);
    value.height = MAX(0.0, value.height);
    PearsComboBoxState(self, YES)[@"intercellSpacing"] = [NSValue valueWithSize:value];
    [self noteNumberOfItemsChanged];
}

- (double)itemHeight
{
    id value = PearsComboBoxState(self, NO)[@"itemHeight"];
    return value == nil ? 16.0 : MAX(0.0, [value doubleValue]);
}

- (void)setItemHeight:(double)value
{
    PearsComboBoxState(self, YES)[@"itemHeight"] =
        @(isfinite(value) ? MAX(0.0, value) : 16.0);
    [self noteNumberOfItemsChanged];
}

- (signed char)isButtonBordered
{
    id value = PearsComboBoxState(self, NO)[@"buttonBordered"];
    return value == nil ? 1 : [value boolValue];
}

- (signed char)buttonBordered { return self.isButtonBordered; }

- (void)setButtonBordered:(signed char)value
{
    PearsComboBoxState(self, YES)[@"buttonBordered"] = @(value != 0);
    [self setNeedsDisplay:YES];
}

- (BOOL)acceptsFirstResponder { return self.isEnabled; }
- (BOOL)mouseDownCanMoveWindow { return NO; }

- (id<NSComboBoxDataSource>)dataSource { return _dataSource; }
- (void)setDataSource:(id<NSComboBoxDataSource>)source
{
    _dataSource = source;
    [self noteNumberOfItemsChanged];
}

- (id<NSTextFieldDelegate>)delegate
{
    @synchronized ([NSComboBox class]) {
        return [PearsComboBoxDelegateMap() objectForKey:self];
    }
}

- (void)setDelegate:(id<NSTextFieldDelegate>)delegate
{
    @synchronized ([NSComboBox class]) {
        NSMapTable *delegates = PearsComboBoxDelegateMap();
        if (delegate == nil)
            [delegates removeObjectForKey:self];
        else
            [delegates setObject:delegate forKey:self];
    }
}

- (NSInteger)numberOfItems
{
    if (self.usesDataSource) {
        id source = self.dataSource;
        if ([source respondsToSelector:@selector(numberOfItemsInComboBox:)]) {
            NSInteger count = [source numberOfItemsInComboBox:self];
            return MAX(0, count);
        }
        return 0;
    }
    return (NSInteger)PearsComboBoxItems(self, NO).count;
}

- (NSInteger)numberOfItemsInComboBoxCell:(id)cell
{
    (void)cell;
    return self.numberOfItems;
}

- (id)itemObjectValueAtIndex:(NSInteger)index
{
    if (index < 0 || index >= self.numberOfItems)
        return nil;
    if (self.usesDataSource)
        return [self comboBoxCell:nil objectValueForItemAtIndex:index];
    return PearsComboBoxItems(self, NO)[(NSUInteger)index];
}

- (id)comboBoxCell:(id)cell objectValueForItemAtIndex:(NSInteger)index
{
    (void)cell;
    id source = self.dataSource;
    if (self.usesDataSource &&
        [source respondsToSelector:@selector(comboBox:objectValueForItemAtIndex:)])
        return [source comboBox:self objectValueForItemAtIndex:index];
    return index >= 0 && index < (NSInteger)PearsComboBoxItems(self, NO).count ?
        PearsComboBoxItems(self, NO)[(NSUInteger)index] : nil;
}

- (NSArray *)objectValues
{
    if (!self.usesDataSource)
        return [PearsComboBoxItems(self, NO) copy] ?: @[];
    NSMutableArray *values = [NSMutableArray arrayWithCapacity:(NSUInteger)self.numberOfItems];
    for (NSInteger index = 0; index < self.numberOfItems; index++) {
        id value = [self itemObjectValueAtIndex:index];
        [values addObject:value ?: [NSNull null]];
    }
    return values;
}

- (NSInteger)indexOfItemWithObjectValue:(id)value
{
    for (NSInteger index = 0; index < self.numberOfItems; index++)
        if ([value isEqual:[self itemObjectValueAtIndex:index]])
            return index;
    return -1;
}

- (void)addItemWithObjectValue:(id)value
{
    if (!self.usesDataSource && value != nil)
        [PearsComboBoxItems(self, YES) addObject:value];
    [self noteNumberOfItemsChanged];
}

- (void)addItemsWithObjectValues:(NSArray *)values
{
    if (!self.usesDataSource && [values isKindOfClass:[NSArray class]])
        [PearsComboBoxItems(self, YES) addObjectsFromArray:values];
    [self noteNumberOfItemsChanged];
}

- (void)insertItemWithObjectValue:(id)value atIndex:(NSInteger)index
{
    NSMutableArray *items = PearsComboBoxItems(self, YES);
    if (!self.usesDataSource && value != nil && index >= 0 && index <= (NSInteger)items.count) {
        NSMutableDictionary *state = PearsComboBoxState(self, YES);
        NSInteger selected = [state[@"selectedIndex"] integerValue];
        [items insertObject:value atIndex:(NSUInteger)index];
        if (selected >= index)
            state[@"selectedIndex"] = @(selected + 1);
    }
    [self noteNumberOfItemsChanged];
}

- (void)removeItemAtIndex:(NSInteger)index
{
    NSMutableArray *items = PearsComboBoxItems(self, NO);
    if (!self.usesDataSource && index >= 0 && index < (NSInteger)items.count) {
        NSMutableDictionary *state = PearsComboBoxState(self, YES);
        NSInteger selected = [state[@"selectedIndex"] integerValue];
        [items removeObjectAtIndex:(NSUInteger)index];
        if (selected == index)
            state[@"selectedIndex"] = @(-1);
        else if (selected > index)
            state[@"selectedIndex"] = @(selected - 1);
    }
    [self noteNumberOfItemsChanged];
}

- (void)removeItemWithObjectValue:(id)value
{
    NSInteger index = [self indexOfItemWithObjectValue:value];
    if (index >= 0)
        [self removeItemAtIndex:index];
}

- (void)removeAllItems
{
    if (!self.usesDataSource)
        [PearsComboBoxItems(self, YES) removeAllObjects];
    [self noteNumberOfItemsChanged];
}

- (void)noteNumberOfItemsChanged
{
    NSMutableDictionary *state = PearsComboBoxState(self, YES);
    NSInteger selected = [state[@"selectedIndex"] integerValue];
    if (selected < 0 || selected >= self.numberOfItems)
        state[@"selectedIndex"] = @(-1);
    // Keep the popup's cached row model in sync with both local and external data.
    state[@"popupItems"] = [self objectValues];
    id table = state[@"popupTable"];
    if ([table respondsToSelector:@selector(reloadData)]) [table reloadData];
    NSInteger selectedIndex = [state[@"selectedIndex"] integerValue];
    if (selectedIndex >= 0 && [table respondsToSelector:@selector(selectRow:byExtendingSelection:)])
        [table selectRow:selectedIndex byExtendingSelection:NO];
    [self setNeedsDisplay:YES];
}

- (NSInteger)indexOfSelectedItem
{
    return [PearsComboBoxState(self, NO)[@"selectedIndex"] integerValue];
}

- (id)objectValueOfSelectedItem
{
    return [self itemObjectValueAtIndex:self.indexOfSelectedItem];
}

- (void)selectItemAtIndex:(NSInteger)index
{
    if (index < 0 || index >= self.numberOfItems)
        return;
    PearsComboBoxState(self, YES)[@"selectedIndex"] = @(index);
    id value = [self itemObjectValueAtIndex:index];
    if (value != nil)
        self.objectValue = value;
    id table = PearsComboBoxState(self, NO)[@"popupTable"];
    if ([table respondsToSelector:@selector(selectRow:byExtendingSelection:)])
        [table selectRow:index byExtendingSelection:NO];
    [self comboBoxCellSelectionDidChange:nil];
}

- (void)selectItemWithObjectValue:(id)value
{
    NSInteger index = [self indexOfItemWithObjectValue:value];
    if (index >= 0)
        [self selectItemAtIndex:index];
}

- (void)deselectItemAtIndex:(NSInteger)index
{
    if (index == self.indexOfSelectedItem) {
        PearsComboBoxState(self, YES)[@"selectedIndex"] = @(-1);
        [self comboBoxCellSelectionDidChange:nil];
        [self setNeedsDisplay:YES];
    }
}

- (void)reloadData { [self noteNumberOfItemsChanged]; }

- (void)scrollItemAtIndexToTop:(NSInteger)index
{
    if (index < 0 || index >= self.numberOfItems) return;
    PearsComboBoxState(self, YES)[@"popupScrollTop"] = @(index);
    id table = PearsComboBoxState(self, NO)[@"popupTable"];
    if ([table respondsToSelector:@selector(scrollRowToVisible:)])
        [(id)table scrollRowToVisible:index];
}

- (void)scrollItemAtIndexToVisible:(NSInteger)index
{
    if (index < 0 || index >= self.numberOfItems) return;
    PearsComboBoxState(self, YES)[@"popupScrollVisible"] = @(index);
    id table = PearsComboBoxState(self, NO)[@"popupTable"];
    if ([table respondsToSelector:@selector(scrollRowToVisible:)])
        [(id)table scrollRowToVisible:index];
}

- (NSUInteger)comboBoxCell:(id)cell indexOfItemWithStringValue:(NSString *)value
{
    (void)cell;
    if (![value isKindOfClass:[NSString class]])
        return NSNotFound;

    id source = self.dataSource;
    if (self.usesDataSource &&
        [source respondsToSelector:@selector(comboBox:indexOfItemWithStringValue:)]) {
        NSUInteger index = [source comboBox:self indexOfItemWithStringValue:value];
        return index < (NSUInteger)self.numberOfItems ? index : NSNotFound;
    }

    NSInteger itemCount = self.numberOfItems;
    for (NSInteger index = 0; index < itemCount; index++) {
        id item = [self itemObjectValueAtIndex:index];
        if ([item isKindOfClass:[NSString class]] && [item isEqualToString:value])
            return (NSUInteger)index;
    }
    return NSNotFound;
}

- (void)setFrameSize:(NSSize)size
{
    [super setFrameSize:size];
    [self setNeedsDisplay:YES];
}

- (void)setStringValue:(NSString *)value
{
    NSString *previous = self.stringValue ?: @"";
    [super setStringValue:value];
    NSString *typed = self.stringValue ?: @"";
    if (typed.length == 0 || [typed isEqualToString:previous])
        return;

    NSUInteger match = [self comboBoxCell:self indexOfItemWithStringValue:typed];
    if (match != NSNotFound) {
        PearsComboBoxState(self, YES)[@"selectedIndex"] = @((NSInteger)match);
        id value = [self itemObjectValueAtIndex:(NSInteger)match];
        if (value != nil) self.objectValue = value;
        id table = PearsComboBoxState(self, NO)[@"popupTable"];
        if ([table respondsToSelector:@selector(selectRow:byExtendingSelection:)])
            [table selectRow:(NSInteger)match byExtendingSelection:NO];
        [self comboBoxCellSelectionIsChanging:nil];
    }
    if (self.completes) {
        NSString *completed = [self comboBox:self completedString:typed];
        if (completed.length > typed.length &&
            [completed rangeOfString:typed
                             options:(NSAnchoredSearch | NSCaseInsensitiveSearch)].location == 0) {
            [super setStringValue:completed];
            SEL selectRange = @selector(setSelectedRange:);
            if ([self respondsToSelector:selectRange])
                ((void (*)(id, SEL, NSRange))objc_msgSend)(
                    self, selectRange, NSMakeRange(typed.length, completed.length - typed.length));
        }
    }
}

- (void)mouseDown:(id)event
{
    (void)event;
    NSMutableDictionary *state = PearsComboBoxState(self, YES);
    NSInteger count = self.numberOfItems;
    NSInteger visible = self.numberOfVisibleItems;
    NSInteger rows = visible > 0 ? MIN(count, visible) : count;
    if (rows <= 0) {
        [self comboBoxCellWillPopUp:nil];
        [self comboBoxCellWillDismiss:nil];
        return;
    }

    NSTableView *table = state[@"popupTable"];
    if (table == nil) {
        table = [[PearsComboBoxPopupTable alloc] initWithFrame:NSZeroRect];
        objc_setAssociatedObject(table, &PearsComboBoxPopupOwnerKey, self,
                                 OBJC_ASSOCIATION_ASSIGN);
        table.dataSource = (id<NSTableViewDataSource>)self;
        table.allowsEmptySelection = NO;
        table.rowHeight = MAX(1.0, self.itemHeight);
        state[@"popupTable"] = table;
    }
    CGFloat rowHeight = MAX(1.0, self.itemHeight);
    if (table.rowHeight != rowHeight)
        table.rowHeight = rowHeight;
    NSSize spacing = self.intercellSpacing;
    if ([table respondsToSelector:@selector(setIntercellSpacing:)])
        ((void (*)(id, SEL, NSSize))objc_msgSend)(table,
            @selector(setIntercellSpacing:), spacing);
    CGFloat popupHeight = rows * rowHeight + MAX(0, rows - 1) * spacing.height;
    CGFloat popupWidth = MAX(self.bounds.size.width, 80.0);
    NSRect anchor = NSMakeRect(0.0, 0.0, self.bounds.size.width, self.bounds.size.height);
    NSRect screenAnchor = self.window != nil ?
        [self.window convertRectToScreen:[self convertRect:anchor toView:nil]] : anchor;
    NSRect popupFrame = NSMakeRect(NSMinX(screenAnchor),
                                   NSMinY(screenAnchor) - popupHeight,
                                   popupWidth, popupHeight);
    // The row model retains screen-space geometry even on hosts without a
    // standalone popup-window implementation.
    state[@"popupScreenFrame"] = @[@(popupFrame.origin.x), @(popupFrame.origin.y),
                                   @(popupFrame.size.width), @(popupFrame.size.height)];
    [table setFrame:NSMakeRect(0.0, 0.0, popupWidth, popupHeight)];
    [table reloadData];
    NSInteger selected = self.indexOfSelectedItem;
    if (selected >= 0) [table selectRow:selected byExtendingSelection:NO];
    NSWindow *popupWindow = state[@"popupWindow"];
    if (popupWindow == nil && self.window != nil) {
        popupWindow = [[NSWindow alloc]
            initWithContentRect:popupFrame
                      styleMask:0
                        backing:NSBackingStoreBuffered
                          defer:NO];
        if (popupWindow != nil)
            state[@"popupWindow"] = popupWindow;
    }
    if (popupWindow != nil) {
        [popupWindow setFrame:popupFrame display:NO];
        popupWindow.contentView = table;
        popupWindow.initialFirstResponder = table;
        [popupWindow makeKeyAndOrderFront:nil];
    } else {
        // Headless hosts cannot create a WindowServer surface. Keep the row
        // view available as a local fallback without changing its model.
        if (table.superview != self) [self addSubview:table];
    }
    state[@"popupVisible"] = @YES;
    [self comboBoxCellWillPopUp:nil];
}

- (void)keyDown:(id)event
{
    if (![self isEnabled]) {
        [super keyDown:event];
        return;
    }
    unsigned short keyCode = [event respondsToSelector:@selector(keyCode)] ?
        (unsigned short)[event keyCode] : 0;
    if (keyCode == 126 || keyCode == 125) {
        NSInteger direction = keyCode == 126 ? -1 : 1;
        NSInteger index = self.indexOfSelectedItem;
        if (index < 0)
            index = direction > 0 ? -1 : self.numberOfItems;
        for (index += direction; index >= 0 && index < self.numberOfItems;
             index += direction) {
            [self selectItemAtIndex:index];
            return;
        }
        return;
    }
    if (keyCode == 36 || keyCode == 76 || keyCode == 53) {
        NSMutableDictionary *state = PearsComboBoxState(self, NO);
        if ([state[@"popupVisible"] boolValue]) {
            PearsComboBoxDismissPopup(self);
        }
        return;
    }
    [super keyDown:event];
}

- (NSInteger)numberOfRowsInTableView:(id)tableView
{
    (void)tableView;
    return self.numberOfItems;
}

- (id)tableView:(id)tableView objectValueForTableColumn:(id)column row:(NSInteger)row
{
    (void)tableView;
    (void)column;
    return [self itemObjectValueAtIndex:row];
}

- (void)tableViewSelectionDidChange:(id)change
{
    (void)change;
    id table = PearsComboBoxState(self, NO)[@"popupTable"];
    NSInteger row = [table respondsToSelector:@selector(selectedRow)] ?
        (NSInteger)[table selectedRow] : -1;
    if (row >= 0 && row < self.numberOfItems) {
        PearsComboBoxState(self, YES)[@"selectedIndex"] = @(row);
        id value = [self itemObjectValueAtIndex:row];
        if (value != nil) self.objectValue = value;
        [self comboBoxCellSelectionIsChanging:nil];
    }
}

- (NSString *)comboBox:(id)cell completedString:(NSString *)string
{
    (void)cell;
    id delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(comboBox:completedString:)])
        return [delegate comboBox:self completedString:string] ?: string;
    id source = self.dataSource;
    if (self.usesDataSource &&
        [source respondsToSelector:@selector(comboBox:completedString:)])
        return [source comboBox:self completedString:string];

    if (!self.completes || ![string isKindOfClass:[NSString class]])
        return string;

    // Completion is only unambiguous when every distinct matching string
    // agrees. Keep the first spelling when candidates differ only by case.
    NSString *match = nil;
    NSInteger itemCount = self.numberOfItems;
    for (NSInteger index = 0; index < itemCount; index++) {
        id item = [self itemObjectValueAtIndex:index];
        if (![item isKindOfClass:[NSString class]] ||
            [item length] < [string length] ||
            [item rangeOfString:string
                        options:(NSAnchoredSearch | NSCaseInsensitiveSearch)].location != 0)
            continue;

        if (match == nil) {
            match = item;
            continue;
        }

        // Repeated copies of the same completion are not ambiguous. Treat
        // case-only variants as the same candidate, while preserving the
        // first item's spelling as the completion result.
        if ([match compare:item options:NSCaseInsensitiveSearch] != NSOrderedSame)
            return string;
    }
    return match ?: string;
}

- (id)accessibilityValueAttribute
{
    return self.stringValue ?: @"";
}

- (NSArray *)accessibilityChildren
{
    NSMutableArray *children = [NSMutableArray array];
    for (NSInteger index = 0; index < self.numberOfItems; index++)
        [children addObject:[self itemObjectValueAtIndex:index] ?: [NSNull null]];
    return children;
}

- (void)comboBoxCellSelectionDidChange:(id)change
{
    [[NSNotificationCenter defaultCenter]
        postNotificationName:NSComboBoxSelectionDidChangeNotification object:self];
    id delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(comboBoxSelectionDidChange:)])
        [delegate comboBoxSelectionDidChange:change];
}

- (void)comboBoxCellSelectionIsChanging:(id)change
{
    [[NSNotificationCenter defaultCenter]
        postNotificationName:NSComboBoxSelectionIsChangingNotification object:self];
    id delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(comboBoxSelectionIsChanging:)])
        [delegate comboBoxSelectionIsChanging:change];
}

- (void)comboBoxCellWillPopUp:(id)notification
{
    id delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(comboBoxWillPopUp:)])
        [delegate comboBoxWillPopUp:notification];
}

- (void)comboBoxCellWillDismiss:(id)notification
{
    id delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(comboBoxWillDismiss:)])
        [delegate comboBoxWillDismiss:notification];
}

@end
