// SPDX-License-Identifier: MIT
#import <AppKit/NSTableViewDiffableDataSource.h>
#import <AppKit/NSTableColumn.h>
#import <AppKit/NSView.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSIndexSet.h>
#import <objc/message.h>
#import <objc/runtime.h>

static NSArray *NSTableDiffableArray(NSArray *value)
{
    return [value isKindOfClass:[NSArray class]] ? value : @[];
}

@implementation NSDiffableDataSourceSnapshot
- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _sectionIdentifiers = @[];
        _itemIdentifiers = @[];
        _itemsBySection = @{};
    }
    return self;
}
- (NSArray *)sectionIdentifiers { return _sectionIdentifiers; }
- (NSArray *)itemIdentifiers { return _itemIdentifiers; }
- (NSInteger)numberOfSections { return (NSInteger)_sectionIdentifiers.count; }
- (NSInteger)numberOfItems { return (NSInteger)_itemIdentifiers.count; }
- (id)sectionIdentifierForIndex:(NSInteger)index
{
    return index < 0 || (NSUInteger)index >= _sectionIdentifiers.count ? nil :
        _sectionIdentifiers[(NSUInteger)index];
}
- (NSInteger)numberOfItemsInSection:(id)sectionIdentifier
{
    return (NSInteger)[_itemsBySection[sectionIdentifier] count];
}
- (id)sectionIdentifierForItemIdentifier:(id)itemIdentifier
{
    for (id section in _sectionIdentifiers)
        if ([_itemsBySection[section] containsObject:itemIdentifier])
            return section;
    return nil;
}
- (NSInteger)indexOfItemIdentifier:(id)itemIdentifier
{
    NSUInteger index = [_itemIdentifiers indexOfObject:itemIdentifier];
    return index == NSNotFound ? -1 : (NSInteger)index;
}
- (NSArray *)itemIdentifiersInSectionWithIdentifier:(id)sectionIdentifier
{
    return sectionIdentifier != nil ? (_itemsBySection[sectionIdentifier] ?: @[]) : @[];
}
- (void)appendSectionsWithIdentifiers:(NSArray *)identifiers
{
    NSMutableArray *sections = [_sectionIdentifiers mutableCopy];
    NSMutableDictionary *items = [_itemsBySection mutableCopy];
    for (id identifier in NSTableDiffableArray(identifiers)) {
        if (identifier == nil || [sections containsObject:identifier])
            continue;
        [sections addObject:identifier];
        items[identifier] = @[];
    }
    _sectionIdentifiers = [sections copy];
    _itemsBySection = [items copy];
}
- (void)appendItemsWithIdentifiers:(NSArray *)identifiers
{
    id section = _sectionIdentifiers.firstObject;
    if (section == nil) {
        section = @"NSTableViewDiffableDefaultSection";
        [self appendSectionsWithIdentifiers:@[section]];
    }
    [self appendItemsWithIdentifiers:identifiers intoSectionWithIdentifier:section];
}
- (void)appendItemsWithIdentifiers:(NSArray *)identifiers
          intoSectionWithIdentifier:(id)sectionIdentifier
{
    if (sectionIdentifier == nil)
        return;
    if (![_sectionIdentifiers containsObject:sectionIdentifier])
        [self appendSectionsWithIdentifiers:@[sectionIdentifier]];
    NSMutableArray *sectionItems = [_itemsBySection[sectionIdentifier] mutableCopy];
    NSMutableArray *allItems = [_itemIdentifiers mutableCopy];
    for (id identifier in NSTableDiffableArray(identifiers)) {
        if (identifier == nil || [allItems containsObject:identifier])
            continue;
        [sectionItems addObject:identifier];
        [allItems addObject:identifier];
    }
    NSMutableDictionary *items = [_itemsBySection mutableCopy];
    items[sectionIdentifier] = [sectionItems copy];
    _itemsBySection = [items copy];
    _itemIdentifiers = [allItems copy];
}
- (void)deleteAllItems
{
    NSMutableDictionary *items = [_itemsBySection mutableCopy];
    for (id section in _sectionIdentifiers)
        items[section] = @[];
    _itemIdentifiers = @[];
    _itemsBySection = [items copy];
}
- (void)deleteItemsWithIdentifiers:(NSArray *)identifiers
{
    NSSet *removed = [NSSet setWithArray:NSTableDiffableArray(identifiers)];
    NSMutableArray *allItems = [_itemIdentifiers mutableCopy];
    [allItems removeObjectsInArray:removed.allObjects];
    NSMutableDictionary *items = [_itemsBySection mutableCopy];
    for (id section in _sectionIdentifiers) {
        NSMutableArray *sectionItems = [items[section] mutableCopy];
        [sectionItems removeObjectsInArray:removed.allObjects];
        items[section] = [sectionItems copy];
    }
    _itemIdentifiers = [allItems copy];
    _itemsBySection = [items copy];
}
- (void)deleteSectionsWithIdentifiers:(NSArray *)identifiers
{
    NSArray *sectionsToDelete = NSTableDiffableArray(identifiers);
    NSMutableArray *sections = [_sectionIdentifiers mutableCopy];
    NSMutableArray *deletedItems = [[NSMutableArray alloc] init];
    NSMutableDictionary *items = [_itemsBySection mutableCopy];
    for (id section in sectionsToDelete) {
        [deletedItems addObjectsFromArray:items[section] ?: @[]];
        [sections removeObject:section];
        [items removeObjectForKey:section];
    }
    _sectionIdentifiers = [sections copy];
    _itemsBySection = [items copy];
    [self deleteItemsWithIdentifiers:deletedItems];
}
- (void)_moveItem:(id)identifier destination:(id)destination after:(BOOL)after
{
    NSInteger sourceIndex = [self indexOfItemIdentifier:identifier];
    NSInteger destinationIndex = [self indexOfItemIdentifier:destination];
    if (sourceIndex < 0 || destinationIndex < 0 || sourceIndex == destinationIndex)
        return;
    NSMutableArray *all = [_itemIdentifiers mutableCopy];
    [all removeObjectAtIndex:(NSUInteger)sourceIndex];
    destinationIndex = [all indexOfObject:destination];
    [all insertObject:identifier atIndex:(NSUInteger)destinationIndex + (after ? 1 : 0)];
    _itemIdentifiers = [all copy];
    id sourceSection = [self sectionIdentifierForItemIdentifier:identifier];
    id targetSection = [self sectionIdentifierForItemIdentifier:destination];
    NSMutableDictionary *items = [_itemsBySection mutableCopy];
    NSMutableArray *sourceItems = [items[sourceSection] mutableCopy];
    [sourceItems removeObject:identifier];
    NSMutableArray *targetItems = [sourceSection isEqual:targetSection] ?
        sourceItems : [items[targetSection] mutableCopy];
    NSUInteger itemIndex = [targetItems indexOfObject:destination];
    [targetItems insertObject:identifier atIndex:itemIndex + (after ? 1 : 0)];
    items[sourceSection] = [sourceItems copy];
    items[targetSection] = [targetItems copy];
    _itemsBySection = [items copy];
}
- (void)moveItemWithIdentifier:(id)identifier beforeItemWithIdentifier:(id)destination
{
    [self _moveItem:identifier destination:destination after:NO];
}
- (void)moveItemWithIdentifier:(id)identifier afterItemWithIdentifier:(id)destination
{
    [self _moveItem:identifier destination:destination after:YES];
}
- (void)reloadItemsWithIdentifiers:(NSArray *)identifiers { (void)identifiers; }
- (void)reconfigureItemsWithIdentifiers:(NSArray *)identifiers { (void)identifiers; }
- (id)copyWithZone:(NSZone *)zone
{
    NSDiffableDataSourceSnapshot *copy =
        [[[self class] allocWithZone:zone] init];
    copy->_sectionIdentifiers = [_sectionIdentifiers copy];
    copy->_itemIdentifiers = [_itemIdentifiers copy];
    copy->_itemsBySection = [_itemsBySection copy];
    return copy;
}
@end

@implementation NSTableViewDiffableDataSource
- (instancetype)initWithTableView:(NSTableView *)tableView
                      cellProvider:(NSTableViewDiffableCellProvider)cellProvider
{
    self = [super init];
    if (self != nil) {
        _tableView = tableView;
        _cellViewProvider = [cellProvider copy];
        [tableView setDataSource:self];
    }
    return self;
}
- (NSDiffableDataSourceSnapshot *)snapshot
{
    id snapshot = objc_getAssociatedObject(self, @selector(snapshot));
    return snapshot ?: [[NSDiffableDataSourceSnapshot alloc] init];
}
- (void)applySnapshot:(NSTableViewDiffableDataSourceSnapshot *)snapshot
    animatingDifferences:(BOOL)animatingDifferences
{
    [self applySnapshot:snapshot animatingDifferences:animatingDifferences completion:^{}];
}
- (void)applySnapshot:(NSTableViewDiffableDataSourceSnapshot *)snapshot
    animatingDifferences:(BOOL)animatingDifferences
             completion:(NSTableViewDiffableSnapshotCompletion)completion
{
    if (![snapshot isKindOfClass:[NSDiffableDataSourceSnapshot class]]) {
        if (completion != nil)
            completion();
        return;
    }
    NSDiffableDataSourceSnapshot *oldSnapshot = self.snapshot;
    objc_setAssociatedObject(self, @selector(snapshot), [snapshot copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    BOOL sectionsChanged = ![oldSnapshot.sectionIdentifiers
        isEqualToArray:snapshot.sectionIdentifiers];
    SEL removeSelector = @selector(removeRowsAtIndexes:withAnimation:);
    SEL insertSelector = @selector(insertRowsAtIndexes:withAnimation:);
    if (!animatingDifferences || sectionsChanged || _tableView == nil ||
        ![_tableView respondsToSelector:removeSelector] ||
        ![_tableView respondsToSelector:insertSelector]) {
        [_tableView reloadData];
    } else {
        NSMutableIndexSet *removed = [NSMutableIndexSet indexSet];
        NSMutableIndexSet *inserted = [NSMutableIndexSet indexSet];
        for (NSUInteger row = 0; row < oldSnapshot.itemIdentifiers.count; ++row) {
            id identifier = oldSnapshot.itemIdentifiers[row];
            NSInteger newRow = [snapshot indexOfItemIdentifier:identifier];
            if (newRow < 0 || (NSUInteger)newRow != row)
                [removed addIndex:row];
        }
        for (NSUInteger row = 0; row < snapshot.itemIdentifiers.count; ++row) {
            id identifier = snapshot.itemIdentifiers[row];
            NSInteger oldRow = [oldSnapshot indexOfItemIdentifier:identifier];
            if (oldRow < 0 || (NSUInteger)oldRow != row)
                [inserted addIndex:row];
        }
        if (removed.count != 0)
            ((void (*)(id, SEL, id, unsigned long long))objc_msgSend)(
                _tableView, removeSelector, removed, _defaultRowAnimation);
        if (inserted.count != 0)
            ((void (*)(id, SEL, id, unsigned long long))objc_msgSend)(
                _tableView, insertSelector, inserted, _defaultRowAnimation);
    }
    if (completion != nil)
        completion();
}
- (NSInteger)numberOfRowsInTableView:(NSTableView *)tableView
{
    (void)tableView;
    return self.snapshot.numberOfItems;
}
- (id)itemIdentifierForRow:(NSInteger)row
{
    NSArray *items = self.snapshot.itemIdentifiers;
    return row < 0 || (NSUInteger)row >= items.count ? nil : items[(NSUInteger)row];
}
- (NSInteger)rowForItemIdentifier:(id)itemIdentifier
{
    return [self.snapshot indexOfItemIdentifier:itemIdentifier];
}
- (NSInteger)rowForSectionIdentifier:(id)sectionIdentifier
{
    NSInteger row = 0;
    for (id section in self.snapshot.sectionIdentifiers) {
        if ([section isEqual:sectionIdentifier])
            return row;
        row += [self.snapshot numberOfItemsInSection:section];
    }
    return -1;
}
- (id)sectionIdentifierForRow:(NSInteger)row
{
    id item = [self itemIdentifierForRow:row];
    return item == nil ? nil : [self.snapshot sectionIdentifierForItemIdentifier:item];
}
- (NSView *)_tableView:(NSTableView *)tableView
 viewForTableColumn:(NSTableColumn *)column row:(NSInteger)row
{
    NSTableViewDiffableCellProvider provider =
        (NSTableViewDiffableCellProvider)_cellViewProvider;
    return provider == nil ? nil : provider(tableView, column, row,
                                             [self itemIdentifierForRow:row]);
}
- (NSView *)_tableView:(NSTableView *)tableView rowViewForRow:(NSInteger)row
{
    NSTableViewDiffableRowViewProvider provider =
        (NSTableViewDiffableRowViewProvider)_rowViewProvider;
    return provider == nil ? nil :
        provider(tableView, row, [self itemIdentifierForRow:row]);
}
- (NSTableViewDiffableRowViewProvider)rowViewProvider
{
    return (NSTableViewDiffableRowViewProvider)_rowViewProvider;
}
- (void)setRowViewProvider:(NSTableViewDiffableRowViewProvider)value
{
    _rowViewProvider = [value copy];
}
- (id)sectionHeaderViewProvider { return _sectionHeaderViewProvider; }
- (void)setSectionHeaderViewProvider:(id)value
{
    _sectionHeaderViewProvider = [value copy];
}
- (unsigned long long)defaultRowAnimation { return _defaultRowAnimation; }
- (void)setDefaultRowAnimation:(unsigned long long)value { _defaultRowAnimation = value; }
@end
