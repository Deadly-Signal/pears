// SPDX-License-Identifier: MIT
#import <AppKit/NSTableHeaderView.h>
#import <AppKit/NSTableView.h>
#import <AppKit/NSTableColumn.h>
#import <AppKit/NSTableHeaderCell.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <math.h>

static char NSTableHeaderResizeOriginKey;
static char NSTableHeaderResizeWidthKey;

@interface NSTableView (PearsHeaderColumnMovement)
- (void)moveColumn:(NSInteger)oldIndex toColumn:(NSInteger)newIndex;
@end

@implementation NSTableHeaderView
- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        _pressedColumn = -1;
        _resizedColumn = -1;
        _draggedColumn = -1;
        _drawsBackground = 1;
    }
    return self;
}
- (NSTableView *)tableView { return _tableView; }
- (void)setTableView:(NSTableView *)value { _tableView = value; }
- (NSInteger)draggedColumn { return _draggedColumn; }
- (double)draggedDistance { return _draggedDistance; }
- (NSInteger)resizedColumn { return _resizedColumn; }
- (BOOL)drawsBackground { return _drawsBackground; }
- (void)setDrawsBackground:(BOOL)value
{
    _drawsBackground = value != NO;
    [self setNeedsDisplay:YES];
}
- (BOOL)isFlipped { return YES; }
- (BOOL)isOpaque { return _drawsBackground; }
- (BOOL)mouseDownCanMoveWindow { return NO; }
- (NSRect)headerRectOfColumn:(NSInteger)column
{
    if (_tableView == nil || column < 0 ||
        (NSUInteger)column >= _tableView.tableColumns.count)
        return NSZeroRect;
    NSRect cellRect = [_tableView rectOfColumn:column];
    return NSMakeRect(cellRect.origin.x, 0.0, cellRect.size.width,
                      NSHeight(self.bounds));
}
- (NSInteger)columnAtPoint:(NSPoint)point
{
    if (_tableView == nil)
        return -1;
    for (NSInteger column = 0;
         (NSUInteger)column < _tableView.tableColumns.count; column++) {
        NSRect rect = [self headerRectOfColumn:column];
        if (!NSIsEmptyRect(rect) && NSPointInRect(point, rect))
            return column;
    }
    return -1;
}
- (void)drawRect:(NSRect)dirtyRect
{
    if (_drawsBackground) {
        [[NSColor controlBackgroundColor] setFill];
        NSRectFill(NSIntersectionRect(self.bounds, dirtyRect));
    }
    if (_tableView == nil)
        return;
    for (NSInteger index = 0;
         (NSUInteger)index < _tableView.tableColumns.count; index++) {
        NSTableColumn *column = _tableView.tableColumns[(NSUInteger)index];
        NSRect rect = [self headerRectOfColumn:index];
        if (column.isHidden || NSIsEmptyRect(NSIntersectionRect(rect, dirtyRect)))
            continue;
        NSTableHeaderCell *cell = column.headerCell;
        if ([cell respondsToSelector:@selector(drawWithFrame:inView:)])
            [cell drawWithFrame:rect inView:self];
    }
}
- (NSMenu *)menuForEvent:(NSEvent *)event
{
    if (_tableView == nil)
        return nil;
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    NSInteger index = [self columnAtPoint:point];
    if (index < 0)
        return nil;
    NSTableHeaderCell *cell = _tableView.tableColumns[(NSUInteger)index].headerCell;
    SEL selector = sel_registerName("menu");
    return [cell respondsToSelector:selector] ?
        ((id (*)(id, SEL))objc_msgSend)(cell, selector) : nil;
}
- (void)mouseDown:(NSEvent *)event
{
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    NSInteger columnIndex = [self columnAtPoint:point];
    _pressedColumn = columnIndex;
    _resizedColumn = -1;
    if (_tableView == nil || columnIndex < 0)
        return;
    NSRect rect = [self headerRectOfColumn:columnIndex];
    NSTableColumn *column = _tableView.tableColumns[(NSUInteger)columnIndex];
    if (column.isResizable && fabs(point.x - NSMaxX(rect)) <= 4.0)
    {
        _resizedColumn = columnIndex;
        objc_setAssociatedObject(self, &NSTableHeaderResizeOriginKey,
            @(point.x), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &NSTableHeaderResizeWidthKey,
            @(column.width), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}
- (void)mouseDragged:(NSEvent *)event
{
    if (_tableView == nil)
        return;
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    if (_resizedColumn < 0 && _pressedColumn >= 0 &&
        (NSUInteger)_pressedColumn < _tableView.tableColumns.count) {
        _draggedDistance = point.x -
            NSMidX([self headerRectOfColumn:_pressedColumn]);
        _draggedColumn = _pressedColumn;
        [self setNeedsDisplay:YES];
        return;
    }
    if (_resizedColumn < 0 ||
        (NSUInteger)_resizedColumn >= _tableView.tableColumns.count)
        return;
    NSTableColumn *column = _tableView.tableColumns[(NSUInteger)_resizedColumn];
    double origin = [objc_getAssociatedObject(self,
        &NSTableHeaderResizeOriginKey) doubleValue];
    double width = [objc_getAssociatedObject(self,
        &NSTableHeaderResizeWidthKey) doubleValue];
    double proposedWidth = width + point.x - origin;
    if (!isfinite(proposedWidth))
        return;
    column.width = MAX(0.0, proposedWidth);
}
- (void)mouseUp:(NSEvent *)event
{
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    if (_draggedColumn >= 0 && _tableView != nil) {
        NSInteger destination = [self columnAtPoint:point];
        if (destination >= 0 && destination != _draggedColumn)
            [_tableView moveColumn:_draggedColumn toColumn:destination];
    } else if (_resizedColumn < 0 && _pressedColumn >= 0 &&
        _tableView != nil && (NSUInteger)_pressedColumn < _tableView.tableColumns.count) {
        id delegate = _tableView.delegate;
        SEL clicked = sel_registerName("tableView:didClickTableColumn:");
        if ([delegate respondsToSelector:clicked])
            ((void (*)(id, SEL, id, id))objc_msgSend)(delegate, clicked,
                _tableView, _tableView.tableColumns[(NSUInteger)_pressedColumn]);
    }
    _pressedColumn = -1;
    _resizedColumn = -1;
    _draggedColumn = -1;
    _draggedDistance = 0.0;
    objc_setAssociatedObject(self, &NSTableHeaderResizeOriginKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &NSTableHeaderResizeWidthKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
@end
