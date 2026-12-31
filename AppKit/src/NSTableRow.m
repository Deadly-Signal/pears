// SPDX-License-Identifier: MIT
#import <AppKit/NSTableRowView.h>
#import <AppKit/NSTableRow.h>
#import <AppKit/NSTableView.h>

@implementation NSTableRow
+ (instancetype)tableRow:(NSInteger)row ofTableView:(NSTableView *)tableView
{
    return [[self alloc] initWithRow:row ofTableView:tableView];
}
- (instancetype)initWithRow:(NSInteger)row ofTableView:(NSTableView *)tableView
{
    self = [super init];
    if (self != nil) {
        _row = row;
        _tableView = tableView;
    }
    return self;
}
- (NSInteger)row { return _row; }
- (NSTableView *)tableView { return _tableView; }
- (NSUInteger)hash
{
    return ((NSUInteger)(__bridge void *)_tableView >> 4) ^
        (NSUInteger)_row;
}
- (BOOL)isEqual:(id)object
{
    if (object == self)
        return YES;
    if (![object isKindOfClass:[NSTableRow class]])
        return NO;
    NSTableRow *other = object;
    return other->_tableView == _tableView && other->_row == _row;
}
- (NSView *)viewAtColumn:(NSInteger)column
{
    NSTableRowView *rowView = [_tableView rowViewAtRow:_row makeIfNecessary:NO];
    return [rowView viewAtColumn:column];
}
- (void)performIfShowingActionButtons:(void (^)(void))block
{
    NSTableRowView *rowView = [_tableView rowViewAtRow:_row makeIfNecessary:NO];
    if (rowView.showingActionButtons && block != nil)
        block();
}
@end
