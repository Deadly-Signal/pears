// SPDX-License-Identifier: MIT
#import <AppKit/NSTableViewCellProxy.h>
#import <AppKit/NSTableView.h>
#import <AppKit/NSTableColumn.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char NSTableProxyViewKey;
static char NSTableProxyColumnIndexKey;

@implementation NSTableViewCellProxy
+ (id)cellForRow:(long long)row column:(long long)column tableView:(id)view
{
    return [[self alloc] initWithRow:row column:column tableView:view];
}
+ (id)cellForRow:(long long)row tableColumn:(NSTableColumn *)column
{
    return [[self alloc] initWithRow:row tableColumn:column];
}
- (instancetype)initWithRow:(long long)row column:(long long)column tableView:(id)view
{
    self = [super initWithRealElement:nil];
    if (self != nil) {
        _row = row;
        objc_setAssociatedObject(self, &NSTableProxyViewKey, view, OBJC_ASSOCIATION_ASSIGN);
        objc_setAssociatedObject(self, &NSTableProxyColumnIndexKey, @(column), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if ([view respondsToSelector:@selector(tableColumns)]) {
            NSArray *columns = [(NSTableView *)view tableColumns];
            if (column >= 0 && (NSUInteger)column < columns.count)
                _tableColumn = columns[(NSUInteger)column];
        }
    }
    return self;
}
- (instancetype)initWithRow:(long long)row tableColumn:(NSTableColumn *)column
{
    self = [super initWithRealElement:nil];
    if (self != nil) { _row = row; _tableColumn = column; }
    return self;
}
- (long long)row { return _row; }
- (long long)column
{
    NSNumber *number = objc_getAssociatedObject(self, &NSTableProxyColumnIndexKey);
    if (number != nil) return number.longLongValue;
    id view = self.tableView;
    if (view != nil && [view respondsToSelector:@selector(tableColumns)]) {
        NSUInteger index = [[view tableColumns] indexOfObjectIdenticalTo:_tableColumn];
        return index == NSNotFound ? -1 : (long long)index;
    }
    return -1;
}
- (id)tableView
{
    id view = objc_getAssociatedObject(self, &NSTableProxyViewKey);
    if (view == nil && [_tableColumn respondsToSelector:@selector(tableView)])
        view = [_tableColumn tableView];
    return view;
}
- (id)cellForProxy
{
    id view = self.tableView;
    long long column = self.column;
    if (view != nil && column >= 0 && [view respondsToSelector:@selector(viewAtColumn:row:makeIfNecessary:)])
        return [view viewAtColumn:column row:_row makeIfNecessary:NO];
    return _realElement;
}
- (id)realElement { return _realElement ?: [self cellForProxy]; }
- (id)editor { id cell = [self cellForProxy]; SEL selector = @selector(currentEditor); return [cell respondsToSelector:selector] ? ((id (*)(id, SEL))objc_msgSend)(cell, selector) : nil; }
- (signed char)isBeingEdited { return self.editor != nil; }
- (Class)alternateParentClass { return _alternateParentClass; }
- (void)setAlternateParentClass:(Class)value { _alternateParentClass = value; }
- (void)accessibilitySetValueAttribute:(id)value { [self _sendDataSourceSetObjectValue:value]; }
- (void)_sendDataSourceSetObjectValue:(id)value
{
    id view = self.tableView;
    if ([view respondsToSelector:@selector(setObjectValue:forTableColumn:row:)])
        ((void (*)(id, SEL, id, id, long long))objc_msgSend)(view,
            @selector(setObjectValue:forTableColumn:row:), value, _tableColumn, _row);
}
- (id)accessibilityParentAttribute { return self.tableView; }
- (id)accessibilityPositionAttribute
{
    id cell = [self cellForProxy];
    return [cell respondsToSelector:@selector(accessibilityPositionAttribute)] ? [cell accessibilityPositionAttribute] : nil;
}
- (id)accessibilitySizeAttribute
{
    id cell = [self cellForProxy];
    return [cell respondsToSelector:@selector(accessibilitySizeAttribute)] ? [cell accessibilitySizeAttribute] : nil;
}
- (id)accessibilityChildrenAttribute { id cell = [self cellForProxy]; return [cell respondsToSelector:@selector(accessibilityChildrenAttribute)] ? [cell accessibilityChildrenAttribute] : @[]; }
- (id)accessibilityChildrenInNavigationOrderAttribute { return [self accessibilityChildrenAttribute]; }
- (id)accessibilityCurrentEditor { return self.editor; }
- (id)accessibilityCustomActions { id cell = [self cellForProxy]; return [cell respondsToSelector:@selector(accessibilityCustomActions)] ? [cell accessibilityCustomActions] : @[]; }
- (id)accessibilityBoundsForRangeAttributeForParameter:(id)value { id cell = [self cellForProxy]; return [cell respondsToSelector:@selector(accessibilityBoundsForRangeAttributeForParameter:)] ? [cell accessibilityBoundsForRangeAttributeForParameter:value] : nil; }
- (long long)accessibilityColumnIndex { return self.column; }
- (signed char)accessibilityIsFocusedAttributeSettable { return 0; }
- (signed char)accessibilityIsValueAttributeSettable { return 1; }
- (void)accessibilitySetFocusedAttribute:(id)value { (void)value; }
- (void)_accessibilityPerformAction:(id)action { [self accessibilityPerformAction:action]; }
- (void)_accessibilityPerformAction:(id)action withValue:(id)value { (void)value; [self accessibilityPerformAction:action]; }
- (void)_accessibilityPopUpButtonCellPressAction:(id)action { [self accessibilityPerformAction:action]; }
- (void)_accessibilityShowMenu:(id)menu { (void)menu; }
- (void)accessibilityPerformAction:(id)action { id cell = [self cellForProxy]; if ([cell respondsToSelector:@selector(accessibilityPerformAction:)]) [cell accessibilityPerformAction:action]; }
- (NSPoint)accessibilityWindowPointForShowMenu { return NSZeroPoint; }
- (BOOL)isEqual:(id)object { return object == self || ([object isKindOfClass:[NSTableViewCellProxy class]] && _row == [(NSTableViewCellProxy *)object row] && self.column == [(NSTableViewCellProxy *)object column] && self.tableView == [(NSTableViewCellProxy *)object tableView]); }
- (NSUInteger)hash { return (NSUInteger)_row ^ (NSUInteger)self.column; }
- (NSString *)description { return [NSString stringWithFormat:@"<NSTableViewCellProxy row=%lld column=%lld>", _row, self.column]; }
@end
