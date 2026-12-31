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

// TODO: implement breadcrumb truncation, hit testing, menus, and drag/drop behavior.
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
    (void)bounds;
    CGFloat width = 0.0;
    for (id cell in self.pathItems)
        width += [cell cellSize].width;
    return NSMakeSize(width, 22.0);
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
    CGFloat x = frame.origin.x;
    CGFloat remaining = frame.size.width;
    for (NSUInteger index = 0; index < cells.count; index++) {
        NSPathComponentCell *cell = cells[index];
        CGFloat width = index + 1 == cells.count ? remaining :
            MIN(remaining, [cell cellSize].width);
        NSRect part = NSMakeRect(x, frame.origin.y, width, frame.size.height);
        [cell _setShouldDrawArrow:index + 1 < cells.count];
        [cell drawWithFrame:part inView:view];
        x += width;
        remaining -= width;
    }
}

@end
