// SPDX-License-Identifier: MIT
#import <AppKit/NSTableColumn.h>
#import <AppKit/NSTableView.h>
#import <Foundation/NSSortDescriptor.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSTableHeaderCell.h>
#import <AppKit/NSTextFieldCell.h>
#import <objc/runtime.h>
#import <objc/message.h>
#include <float.h>
#include <math.h>

@interface NSTableView (PearsColumnInvalidation)
- (void)_invalidateTableGeometry;
@end

static char PearsTableColumnTitleKey;
static char PearsTableColumnUserInterfaceIdentifierKey;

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
- (NSTableColumnCachedPosition)_cachedPosition
{
    NSTableColumnCachedPosition position;
    position.origin = _cachedPosition.origin;
    position.length = _cachedPosition.length;
    return position;
}
- (void)_setCachedPosition:(NSTableColumnCachedPosition)position
{
    if (isfinite(position.origin) && isfinite(position.length) &&
        position.length >= 0.0) {
        _cachedPosition.origin = position.origin;
        _cachedPosition.length = position.length;
    }
}
- (double)width { return _width; }
- (void)setWidth:(double)value
{
    if (!isfinite(value))
        return;
    if (value < _minWidth)
        value = _minWidth;
    if (value > _maxWidth)
        value = _maxWidth;
    if (_width == value)
        return;
    double oldWidth = _width;
    NSTableView *tableView = _tableView;
    SEL willResize = sel_registerName("_column:willResizeToWidth:");
    if (tableView != nil && [tableView respondsToSelector:willResize]) {
        void (*sendWillResize)(id, SEL, id, double) =
            (void (*)(id, SEL, id, double))(void *)objc_msgSend;
        sendWillResize(tableView, willResize, self, value);
    }
    SEL delegateWillResize = sel_registerName("tableView:column:willResizeToWidth:");
    id delegate = tableView.delegate;
    if ([delegate respondsToSelector:delegateWillResize]) {
        double (*sendDelegate)(id, SEL, id, id, double) =
            (double (*)(id, SEL, id, id, double))(void *)objc_msgSend;
        double proposed = sendDelegate(delegate, delegateWillResize,
                                       tableView, self, value);
        if (isfinite(proposed))
            value = fmax(_minWidth, fmin(_maxWidth, proposed));
    }
    _width = value;
    _cachedPosition.length = value;
    SEL didResize = sel_registerName("_column:didResizeFromWidth:");
    if (tableView != nil && [tableView respondsToSelector:didResize]) {
        void (*sendDidResize)(id, SEL, id, double) =
            (void (*)(id, SEL, id, double))(void *)objc_msgSend;
        sendDidResize(tableView, didResize, self, oldWidth);
    } else if (tableView != nil) {
        [tableView setNeedsDisplay:YES];
    }
}
- (double)minWidth { return _minWidth; }
- (void)setMinWidth:(double)value
{
    if (!isfinite(value) || value < 0.0 || _minWidth == value)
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
    value = fmax(value, _minWidth);
    if (_maxWidth == value)
        return;
    _maxWidth = value;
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
    if ([self.title isEqualToString:copiedTitle])
        return;
    objc_setAssociatedObject(self, &PearsTableColumnTitleKey, copiedTitle,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    // Tahoe forwards the title to the current header cell after storing it.
    [_headerCell setStringValue:copiedTitle];
    [_tableView setNeedsDisplay:YES];
}
- (NSTableHeaderCell *)headerCell { return _headerCell; }
- (void)setHeaderCell:(NSTableHeaderCell *)value
{
    if (_headerCell == value)
        return;
    _headerCell = value;
    if (value != nil) {
        [value setStringValue:self.title];
    }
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
    unsigned int userResize = (value & 1U) != 0;
    unsigned int autoResize = (value & 2U) != 0;
    if (_cFlags.userResizingAllowed == userResize &&
        _cFlags.autoResizingAllowed == autoResize)
        return;
    _cFlags.userResizingAllowed = userResize;
    _cFlags.autoResizingAllowed = autoResize;
    [_tableView setNeedsDisplay:YES];
}
- (signed char)isResizable { return _cFlags.userResizingAllowed; }
- (void)setResizable:(signed char)value
{
    unsigned int allowed = value != 0;
    if (_cFlags.userResizingAllowed == allowed)
        return;
    _cFlags.userResizingAllowed = allowed;
    [_tableView setNeedsDisplay:YES];
}
- (NSString *)headerToolTip { return _headerToolTip; }
- (void)setHeaderToolTip:(NSString *)value { _headerToolTip = [value copy]; }
- (signed char)isHidden { return _cFlags.hidden; }
- (void)setHidden:(signed char)value
{
    unsigned int hidden = value != 0;
    if (_cFlags.hidden == hidden)
        return;
    _cFlags.hidden = hidden;
    [_tableView _invalidateTableGeometry];
}
- (id)userInterfaceItemIdentifier
{
    return objc_getAssociatedObject(self, &PearsTableColumnUserInterfaceIdentifierKey);
}
- (void)setUserInterfaceItemIdentifier:(id)identifier
{
    objc_setAssociatedObject(self, &PearsTableColumnUserInterfaceIdentifierKey,
                             [identifier copy], OBJC_ASSOCIATION_COPY_NONATOMIC);
}
- (void)setAccessibilityIdentifier:(id)identifier
{
    [self setUserInterfaceItemIdentifier:identifier];
}
- (double)_outlineIndetantionSafeMinWidth
{
    // TODO: Match the outline-column indentation calculation after its layout
    // rules are validated against Tahoe runtime behavior.
    return _minWidth;
}
- (void)sizeToFit
{
    // TODO: Confirm whether Tahoe includes header-cell margins and sort glyph
    // reservation in its width calculation.
    NSRect bounds = NSMakeRect(0.0, 0.0, DBL_MAX / 4.0, 0.0);
    NSCell *cell = _headerCell;
    if (cell == nil)
        return;
    NSSize size = [cell cellSizeForBounds:bounds];
    if (isfinite(size.width) && size.width >= 0.0)
        self.width = fmax(_minWidth, fmin(_maxWidth, size.width));
}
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
