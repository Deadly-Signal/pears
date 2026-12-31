// SPDX-License-Identifier: MIT
#import <AppKit/NSPathCell.h>
#import <AppKit/NSPathControl.h>
#import <AppKit/NSPathComponentCell.h>
#import <AppKit/NSGraphics.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSURL.h>
#import <objc/runtime.h>
#import <math.h>

@interface NSPathComponentCell (PearsPathCellArrow)
- (void)_setShouldDrawArrow:(BOOL)value;
@end

static char PearsPathCellStateKey;

static NSMutableDictionary *PearsPathCellState(NSPathCell *cell)
{
    NSMutableDictionary *state = objc_getAssociatedObject(cell, &PearsPathCellStateKey);
    if (state == nil) {
        state = [NSMutableDictionary dictionary];
        state[@"items"] = [NSMutableArray array];
        objc_setAssociatedObject(cell, &PearsPathCellStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

@implementation NSPathCell

- (NSArray *)pathItems { return _pathItems ?: PearsPathCellState(self)[@"items"]; }
- (void)setPathItems:(NSArray *)items
{
    _pathItems = [items mutableCopy];
}
- (NSURL *)URL
{
    id last = self.pathItems.lastObject;
    return [last respondsToSelector:@selector(URL)] ? [last URL] : nil;
}
- (void)setURL:(NSURL *)url
{
    NSMutableArray *items = [NSMutableArray array];
    if (url != nil) {
        NSPathComponentCell *cell = [[NSPathComponentCell alloc] initTextCell:
                                      url.lastPathComponent ?: url.absoluteString];
        cell.URL = url;
        [items addObject:cell];
    }
    self.pathItems = items;
}
- (NSArray *)pathComponentCells { return self.pathItems; }
- (void)setPathComponentCells:(NSArray *)cells { self.pathItems = cells; }
- (long long)pathStyle { return _pathStyle; }
- (void)setPathStyle:(long long)value { _pathStyle = value; }
- (NSColor *)backgroundColor { return _backgroundColor; }
- (void)setBackgroundColor:(NSColor *)value
{
    _backgroundColor = value;
}
- (NSPathComponentCell *)clickedPathComponentCell
{
    return [_clickedItem respondsToSelector:@selector(pathComponentCell)] ?
        [_clickedItem pathComponentCell] : nil;
}
- (NSSize)cellSizeForBounds:(NSRect)bounds
{
    CGFloat width = 0.0;
    for (id cell in self.pathItems)
        width += [cell cellSize].width;
    return NSMakeSize(fmin(width, fmax(0.0, bounds.size.width)), 22.0);
}
- (void)drawWithFrame:(NSRect)frame inView:(id)view
{
    if (_backgroundColor != nil) {
        [_backgroundColor setFill];
        NSRectFill(frame);
    }
    [self drawInteriorWithFrame:frame inView:view];
}
- (void)drawInteriorWithFrame:(NSRect)frame inView:(id)view
{
    NSArray *cells = self.pathItems;
    if (cells.count == 0) {
        [super drawInteriorWithFrame:frame inView:view];
        return;
    }
    CGFloat widths[cells.count];
    CGFloat naturalWidth = 0.0;
    CGFloat minimumTotal = 0.0;
    for (NSUInteger index = 0; index < cells.count; index++) {
        NSPathComponentCell *cell = cells[index];
        widths[index] = [cell _fullWidth];
        naturalWidth += widths[index];
        minimumTotal += [cell _minWidth];
    }
    if (naturalWidth > frame.size.width && minimumTotal < naturalWidth) {
        CGFloat shrink = naturalWidth - fmax(minimumTotal, frame.size.width);
        CGFloat flexible = naturalWidth - minimumTotal;
        for (NSUInteger index = 0; index < cells.count; index++) {
            NSPathComponentCell *cell = cells[index];
            widths[index] -= shrink * (widths[index] - [cell _minWidth]) / flexible;
        }
    }
    CGFloat x = frame.origin.x;
    for (NSUInteger index = 0; index < cells.count; index++) {
        NSPathComponentCell *cell = cells[index];
        CGFloat width = index + 1 == cells.count ?
            fmax(0.0, NSMaxX(frame) - x) : fmin(widths[index], fmax(0.0, NSMaxX(frame) - x));
        NSRect part = NSMakeRect(x, frame.origin.y, width, frame.size.height);
        [cell _setIsFirstItem:index == 0];
        [cell _setIsLastItem:index + 1 == cells.count];
        [cell _setShouldDrawArrow:index + 1 < cells.count];
        [cell drawWithFrame:part inView:view];
        x += width;
    }
}

// TODO: Add breadcrumb hit-testing and menu/drag dispatch when NSPathControl
// exposes the required interaction contract.
@end
