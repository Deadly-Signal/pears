// SPDX-License-Identifier: MIT
#import <AppKit/NSOutlineView.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableSet.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

@implementation NSOutlineView

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        _draggedItems = [[NSMutableArray alloc] init];
        _autoExpandedItems = [[NSMutableArray alloc] init];
        _expandSet = [[NSMutableSet alloc] init];
        _expandSetToExpandItemsInto = [[NSMutableSet alloc] init];
        _trackingRow = -1;
    }
    return self;
}

- (NSTableColumn *)outlineTableColumn { return _outlineTableColumn; }
- (void)setOutlineTableColumn:(NSTableColumn *)column
{
    _outlineTableColumn = column;
    if (column != nil && ![self.tableColumns containsObject:column])
        [self addTableColumn:column];
}
- (double)indentationPerLevel
{
    return _indentationPerLevel == 0 ? 16.0 : _indentationPerLevel;
}
- (void)setIndentationPerLevel:(double)value
{
    if (!isfinite(value) || value < 0.0)
        value = 0.0;
    _indentationPerLevel = (long long)llround(value);
}
- (BOOL)indentationMarkerFollowsCell { return _indentationMarkerInCell; }
- (void)setIndentationMarkerFollowsCell:(BOOL)value
{
    _indentationMarkerInCell = value;
}
- (BOOL)autoresizesOutlineColumn { return _ovFlags.autoresizesOutlineColumn; }
- (void)setAutoresizesOutlineColumn:(BOOL)value
{
    _ovFlags.autoresizesOutlineColumn = value;
}
- (BOOL)autosaveExpandedItems { return _ovFlags.autoSaveExpandItems; }
- (void)setAutosaveExpandedItems:(BOOL)value
{
    _ovFlags.autoSaveExpandItems = value;
}
- (BOOL)stronglyReferencesItems { return _ovFlags.stronglyReferencesItems; }
- (void)setStronglyReferencesItems:(BOOL)value
{
    _ovFlags.stronglyReferencesItems = value;
}
- (long long)numberOfRows { return _numberOfRows; }
- (void)reloadData
{
    [super reloadData];
    _numberOfRows = super.numberOfRows;
}
- (long long)rowForItem:(id)item
{
    (void)item;
    // TODO: Resolve row entries from a live outline data source.
    return -1;
}
- (id)itemAtRow:(long long)row
{
    (void)row;
    // TODO: Resolve the item from Tahoe-compatible row-entry storage.
    return nil;
}
- (BOOL)isItemExpanded:(id)item
{
    return item != nil && [_expandSet containsObject:item];
}
- (BOOL)isExpandable:(id)item
{
    (void)item;
    // TODO: Query the outline data source's item-expandability callback.
    return NO;
}
- (void)expandItem:(id)item { [self expandItem:item expandChildren:NO]; }
- (void)collapseItem:(id)item { [self collapseItem:item collapseChildren:NO]; }
- (void)expandItem:(id)item expandChildren:(BOOL)expandChildren
{
    (void)expandChildren;
    if (item == nil)
        return;
    if (_expandSet == nil)
        _expandSet = [[NSMutableSet alloc] init];
    [_expandSet addObject:item];
}
- (void)collapseItem:(id)item collapseChildren:(BOOL)collapseChildren
{
    (void)collapseChildren;
    if (item == nil)
        return;
    [_expandSet removeObject:item];
}

@end
