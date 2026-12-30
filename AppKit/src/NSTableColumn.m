// SPDX-License-Identifier: MIT
#import <AppKit/NSTableColumn.h>
#import <AppKit/NSTableView.h>
#import <Foundation/NSSortDescriptor.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSTableHeaderCell.h>
#import <AppKit/NSTextFieldCell.h>
#import <objc/runtime.h>
#include <float.h>
#include <math.h>

static char PearsTableColumnTitleKey;

@implementation NSTableColumn

- (instancetype)init
{
    return [self initWithIdentifier:@""];
}

- (instancetype)initWithIdentifier:(id)identifier
{
    self = [super init];
    if (self != nil) {
        _identifier = [identifier copy];
        _width = 100.0;
        _minWidth = 10.0;
        _maxWidth = DBL_MAX;
        _cachedPosition.origin = 0.0;
        _cachedPosition.length = _width;
        _cFlags.userResizingAllowed = 1;
        _cFlags.autoResizingAllowed = 1;
        _headerCell = [[NSTableHeaderCell alloc] init];
        NSTextFieldCell *dataCell = [[NSTextFieldCell alloc] initTextCell:@""];
        dataCell.editable = YES;
        dataCell.selectable = YES;
        _dataCell = dataCell;
    }
    return self;
}

- (id)identifier { return _identifier; }
- (void)setIdentifier:(id)value { _identifier = [value copy]; }
- (NSTableView *)tableView { return _tableView; }
- (void)setTableView:(NSTableView *)value { _tableView = value; }
- (double)width { return _width; }
- (void)setWidth:(double)value
{
    if (!isfinite(value))
        return;
    if (value < _minWidth)
        value = _minWidth;
    if (value > _maxWidth)
        value = _maxWidth;
    _width = value;
    _cachedPosition.length = value;
}
- (double)minWidth { return _minWidth; }
- (void)setMinWidth:(double)value
{
    if (!isfinite(value) || value < 0.0)
        return;
    _minWidth = value;
    if (_maxWidth < value)
        _maxWidth = value;
    if (_width < value)
        [self setWidth:value];
}
- (double)maxWidth { return _maxWidth; }
- (void)setMaxWidth:(double)value
{
    if (!isfinite(value) || value < 0.0)
        return;
    _maxWidth = fmax(value, _minWidth);
    if (_width > _maxWidth)
        [self setWidth:_maxWidth];
}
- (NSString *)title
{
    return objc_getAssociatedObject(self, &PearsTableColumnTitleKey) ?: @"";
}
- (void)setTitle:(NSString *)value
{
    NSString *copiedTitle = [value copy] ?: @"";
    objc_setAssociatedObject(self, &PearsTableColumnTitleKey, copiedTitle,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    // Tahoe forwards the title to the current header cell after storing it.
    [_headerCell setStringValue:copiedTitle];
}
- (NSTableHeaderCell *)headerCell { return _headerCell; }
- (void)setHeaderCell:(NSTableHeaderCell *)value
{
    if (_headerCell == value)
        return;
    _headerCell = value;
    [value setStringValue:self.title];
    NSTableView *tableView = _tableView;
    if (tableView != nil)
        [tableView reloadData];
}
- (NSCell *)dataCell { return _dataCell; }
- (void)setDataCell:(NSCell *)value
{
    if (_dataCell == value)
        return;
    _dataCell = value;
    NSTableView *tableView = _tableView;
    if (tableView != nil)
        [tableView reloadData];
}
- (signed char)isEditable { return _cFlags.isEditable; }
- (void)setEditable:(signed char)value { _cFlags.isEditable = value != 0; }
- (NSSortDescriptor *)sortDescriptorPrototype { return _sortDescriptorPrototype; }
- (void)setSortDescriptorPrototype:(NSSortDescriptor *)value
{
    _sortDescriptorPrototype = [value copy];
}
- (unsigned long long)resizingMask
{
    return ((unsigned long long)_cFlags.autoResizingAllowed << 1) |
        ((unsigned long long)_cFlags.userResizingAllowed << 0);
}
- (void)setResizingMask:(unsigned long long)value
{
    _cFlags.userResizingAllowed = (value & 1U) != 0;
    _cFlags.autoResizingAllowed = (value & 2U) != 0;
}
- (signed char)isResizable { return _cFlags.userResizingAllowed; }
- (void)setResizable:(signed char)value
{
    _cFlags.userResizingAllowed = value != 0;
}
- (NSString *)headerToolTip { return _headerToolTip; }
- (void)setHeaderToolTip:(NSString *)value { _headerToolTip = [value copy]; }
- (signed char)isHidden { return _cFlags.hidden; }
- (void)setHidden:(signed char)value { _cFlags.hidden = value != 0; }
- (NSCell *)dataCellForRow:(long long)row
{
    (void)row;
    return _dataCell;
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [self initWithIdentifier:[coder decodeObjectForKey:@"NSTableColumnIdentifier"]];
    if (self != nil) {
        self.width = [coder decodeDoubleForKey:@"NSTableColumnWidth"];
        self.minWidth = [coder decodeDoubleForKey:@"NSTableColumnMinWidth"];
        self.maxWidth = [coder decodeDoubleForKey:@"NSTableColumnMaxWidth"];
        self.title = [coder decodeObjectForKey:@"NSTableColumnTitle"] ?: @"";
        self.headerToolTip =
            [coder decodeObjectForKey:@"NSTableColumnHeaderToolTip"];
        self.editable = [coder decodeBoolForKey:@"NSTableColumnEditable"];
        self.hidden = [coder decodeBoolForKey:@"NSTableColumnHidden"];
        self.resizingMask =
            (unsigned long long)[coder decodeIntegerForKey:@"NSTableColumnResizingMask"];
        NSTableHeaderCell *headerCell =
            [coder decodeObjectForKey:@"NSTableColumnHeaderCell"];
        if (headerCell != nil)
            self.headerCell = headerCell;
        _dataCell = [coder decodeObjectForKey:@"NSTableColumnDataCell"];
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:_identifier forKey:@"NSTableColumnIdentifier"];
    [coder encodeDouble:_width forKey:@"NSTableColumnWidth"];
    [coder encodeDouble:_minWidth forKey:@"NSTableColumnMinWidth"];
    [coder encodeDouble:_maxWidth forKey:@"NSTableColumnMaxWidth"];
    [coder encodeObject:self.title forKey:@"NSTableColumnTitle"];
    [coder encodeObject:_headerToolTip forKey:@"NSTableColumnHeaderToolTip"];
    [coder encodeBool:_cFlags.isEditable forKey:@"NSTableColumnEditable"];
    [coder encodeBool:_cFlags.hidden forKey:@"NSTableColumnHidden"];
    [coder encodeInteger:(long long)self.resizingMask
                  forKey:@"NSTableColumnResizingMask"];
    [coder encodeObject:_headerCell forKey:@"NSTableColumnHeaderCell"];
    [coder encodeObject:_dataCell forKey:@"NSTableColumnDataCell"];
}

@end
