// SPDX-License-Identifier: MIT
#import <AppKit/NSComboBox.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSNotification.h>
#import <objc/runtime.h>

NSNotificationName const NSComboBoxSelectionDidChangeNotification =
    @"_NSComboBoxSelectionDidChangeNotification";
NSNotificationName const NSComboBoxSelectionIsChangingNotification =
    @"_NSComboBoxSelectionIsChangingNotification";

static char PearsComboBoxStateKey;
static char PearsComboBoxDelegateKey;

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
    [self setNeedsDisplay:YES];
}

- (signed char)hasVerticalScroller
{
    return [PearsComboBoxState(self, NO)[@"hasVerticalScroller"] boolValue];
}

- (void)setHasVerticalScroller:(signed char)value
{
    PearsComboBoxState(self, YES)[@"hasVerticalScroller"] = @(value != 0);
}

- (id<NSComboBoxDataSource>)dataSource { return _dataSource; }
- (void)setDataSource:(id<NSComboBoxDataSource>)source
{
    _dataSource = source;
    [self noteNumberOfItemsChanged];
}

- (id<NSTextFieldDelegate>)delegate
{
    return objc_getAssociatedObject(self, &PearsComboBoxDelegateKey);
}

- (void)setDelegate:(id<NSTextFieldDelegate>)delegate
{
    objc_setAssociatedObject(self, &PearsComboBoxDelegateKey, delegate,
                             OBJC_ASSOCIATION_ASSIGN);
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
    if (!self.usesDataSource && value != nil && index >= 0 && index <= (NSInteger)items.count)
        [items insertObject:value atIndex:(NSUInteger)index];
    [self noteNumberOfItemsChanged];
}

- (void)removeItemAtIndex:(NSInteger)index
{
    NSMutableArray *items = PearsComboBoxItems(self, NO);
    if (!self.usesDataSource && index >= 0 && index < (NSInteger)items.count)
        [items removeObjectAtIndex:(NSUInteger)index];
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
        [self setNeedsDisplay:YES];
    }
}

- (void)reloadData { [self noteNumberOfItemsChanged]; }

- (void)scrollItemAtIndexToTop:(NSInteger)index
{
    (void)index;
    // TODO: Connect scrolling to the native popup table once popup presentation exists.
}

- (void)scrollItemAtIndexToVisible:(NSInteger)index
{
    (void)index;
    // TODO: Connect scrolling to the native popup table once popup presentation exists.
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

- (NSString *)comboBox:(id)cell completedString:(NSString *)string
{
    (void)cell;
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
