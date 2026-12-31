// SPDX-License-Identifier: MIT
#import <AppKit/NSSegmentedCell.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSStringDrawing.h>
#import <AppKit/NSAccessibilityElement.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <math.h>

@interface PearsSegmentedCellItem : NSObject {
@public
    NSString *label;
    NSImage *image;
    double width;
    NSInteger tag;
    BOOL enabled;
    BOOL selected;
    NSMenu *menu;
}
@end
@implementation PearsSegmentedCellItem
@end

static PearsSegmentedCellItem *PearsSegmentAt(NSSegmentedCell *cell,
                                               NSInteger index)
{
    if (index < 0 || index >= (NSInteger)cell->_segmentItems.count)
        return nil;
    id item = cell->_segmentItems[(NSUInteger)index];
    return [item isKindOfClass:[PearsSegmentedCellItem class]] ? item : nil;
}

@implementation NSSegmentedCell

- (instancetype)init
{
    self = [super initTextCell:@""];
    if (self != nil) {
        _segmentItems = [NSMutableArray array];
        _selectedSegment = -1;
        _keySegment = -1;
        _seFlags.trackingMode = 0;
        _seFlags.style = 2;
    }
    return self;
}
- (NSInteger)segmentCount { return (NSInteger)_segmentItems.count; }
- (void)setSegmentCount:(NSInteger)count
{
    count = MAX(0, MIN(count, 4096));
    while ((NSInteger)_segmentItems.count > count)
        [_segmentItems removeLastObject];
    while ((NSInteger)_segmentItems.count < count) {
        PearsSegmentedCellItem *item = [[PearsSegmentedCellItem alloc] init];
        item->width = 0.0;
        item->enabled = YES;
        [_segmentItems addObject:item];
    }
    if (_selectedSegment >= count) _selectedSegment = -1;
}
- (NSInteger)selectedSegment { return _selectedSegment; }
- (void)setSelectedSegment:(NSInteger)value
{
    if (value < -1 || value >= self.segmentCount) return;
    _selectedSegment = value;
    for (NSInteger index = 0; index < self.segmentCount; index++)
        PearsSegmentAt(self, index)->selected = index == value;
}
- (NSInteger)segmentStyle { return _seFlags.style; }
- (void)setSegmentStyle:(NSInteger)value
{
    _seFlags.style = (unsigned int)(value & 255);
}
- (unsigned long long)trackingMode { return _seFlags.trackingMode; }
- (void)setTrackingMode:(unsigned long long)value
{
    _seFlags.trackingMode = (unsigned int)(value & 7U);
}
- (NSString *)labelForSegment:(NSInteger)index
{
    PearsSegmentedCellItem *item = PearsSegmentAt(self, index);
    return item == nil ? nil : item->label;
}
- (void)setLabel:(NSString *)value forSegment:(NSInteger)index
{
    PearsSegmentedCellItem *item = PearsSegmentAt(self, index);
    if (item != nil) item->label = [value copy];
}
- (NSImage *)imageForSegment:(NSInteger)index
{
    PearsSegmentedCellItem *item = PearsSegmentAt(self, index);
    return item == nil ? nil : item->image;
}
- (void)setImage:(NSImage *)value forSegment:(NSInteger)index
{
    PearsSegmentedCellItem *item = PearsSegmentAt(self, index);
    if (item != nil) item->image = value;
}
- (signed char)isSelectedForSegment:(NSInteger)index
{
    PearsSegmentedCellItem *item = PearsSegmentAt(self, index);
    return item != nil && item->selected;
}
- (void)setSelected:(signed char)value forSegment:(NSInteger)index
{
    PearsSegmentedCellItem *item = PearsSegmentAt(self, index);
    if (item == nil) return;
    item->selected = value != 0;
    if (item->selected) {
        _selectedSegment = index;
        if (_seFlags.trackingMode != 2) {
            for (NSInteger other = 0; other < self.segmentCount; other++)
                if (other != index) PearsSegmentAt(self, other)->selected = NO;
        }
    } else if (_selectedSegment == index) {
        _selectedSegment = -1;
    }
}
- (signed char)isEnabledForSegment:(NSInteger)index
{
    PearsSegmentedCellItem *item = PearsSegmentAt(self, index);
    return item != nil && item->enabled;
}
- (void)setEnabled:(signed char)value forSegment:(NSInteger)index
{
    PearsSegmentedCellItem *item = PearsSegmentAt(self, index);
    if (item != nil) item->enabled = value != 0;
}
- (void)setWidth:(double)value forSegment:(NSInteger)index
{
    PearsSegmentedCellItem *item = PearsSegmentAt(self, index);
    if (item != nil)
        item->width = isfinite(value) ? fmax(0.0, value) : 0.0;
}
- (double)widthForSegment:(NSInteger)index
{
    PearsSegmentedCellItem *item = PearsSegmentAt(self, index);
    return item == nil ? 0.0 : item->width;
}
- (void)setTag:(NSInteger)value forSegment:(NSInteger)index
{
    PearsSegmentedCellItem *item = PearsSegmentAt(self, index);
    if (item != nil) item->tag = value;
}
- (NSInteger)tagForSegment:(NSInteger)index
{
    PearsSegmentedCellItem *item = PearsSegmentAt(self, index);
    return item == nil ? 0 : item->tag;
}
- (void)setMenu:(NSMenu *)value forSegment:(NSInteger)index
{
    PearsSegmentedCellItem *item = PearsSegmentAt(self, index);
    if (item != nil) item->menu = value;
}
- (NSMenu *)menuForSegment:(NSInteger)index
{
    PearsSegmentedCellItem *item = PearsSegmentAt(self, index);
    return item == nil ? nil : item->menu;
}
- (NSRect)rectForSegment:(NSInteger)index inFrame:(NSRect)frame
{
    if (index < 0 || index >= self.segmentCount) return NSZeroRect;
    CGFloat x = frame.origin.x;
    CGFloat totalFixed = 0.0;
    NSUInteger automatic = 0;
    for (NSInteger cursor = 0; cursor < self.segmentCount; cursor++) {
        double width = [self widthForSegment:cursor];
        if (width > 0.0) totalFixed += width;
        else automatic++;
    }
    CGFloat each = automatic == 0 ? 0.0 :
        MAX(0.0, frame.size.width - totalFixed) / (CGFloat)automatic;
    for (NSInteger cursor = 0; cursor < index; cursor++) {
        double width = [self widthForSegment:cursor];
        x += width > 0.0 ? width : each;
    }
    double width = [self widthForSegment:index];
    if (width <= 0.0) width = each;
    return NSMakeRect(x, frame.origin.y, width, frame.size.height);
}
- (NSInteger)indexOfSegmentContainingPoint:(NSPoint)point inCellFrame:(NSRect)frame
{
    for (NSInteger index = 0; index < self.segmentCount; index++) {
        NSRect rect = [self rectForSegment:index inFrame:frame];
        if (point.x >= rect.origin.x && point.x <= NSMaxX(rect) &&
            point.y >= rect.origin.y && point.y <= NSMaxY(rect))
            return index;
    }
    return -1;
}
- (void)drawWithFrame:(NSRect)frame inView:(id)view
{
    _lastBounds = frame;
    [self drawInteriorWithFrame:frame inView:view];
}
- (void)drawSegment:(NSInteger)index inFrame:(NSRect)frame withView:(id)view
{
    PearsSegmentedCellItem *item = PearsSegmentAt(self, index);
    if (item == nil) return;
    NSRect rect = [self rectForSegment:index inFrame:frame];
    if (item->selected || !item->enabled) {
        [(item->enabled ? [NSColor selectedControlColor] :
          [NSColor controlBackgroundColor]) setFill];
        NSRectFill(rect);
    }
    if (_seFlags.style != 0) {
        [[NSColor grayColor] setStroke];
        NSFrameRect(rect);
    }
    if (item->image != nil) {
        NSSize imageSize = item->image.size;
        CGFloat labelWidth = item->label == nil ? 0.0 :
            [item->label sizeWithAttributes:nil].width;
        CGFloat gap = labelWidth > 0.0 ? 4.0 : 0.0;
        CGFloat totalWidth = imageSize.width + gap + labelWidth;
        NSRect imageRect = NSMakeRect(rect.origin.x + (rect.size.width-totalWidth)/2.0,
                                      rect.origin.y + (rect.size.height-imageSize.height)/2.0,
                                      imageSize.width, imageSize.height);
        [item->image drawInRect:imageRect fromRect:NSZeroRect
                      operation:NSCompositeSourceOver fraction:item->enabled ? 1.0 : 0.5];
        if (item->label != nil) {
            NSCell *labelCell = [[NSCell alloc] initTextCell:item->label];
            [labelCell drawWithFrame:NSMakeRect(NSMaxX(imageRect) + gap, rect.origin.y,
                fmax(0.0, rect.size.width - (NSMaxX(imageRect) + gap - rect.origin.x)),
                rect.size.height) inView:view];
        }
    } else if (item->label != nil) {
        NSCell *labelCell = [[NSCell alloc] initTextCell:item->label];
        [labelCell drawWithFrame:rect inView:view];
    }
}
- (void)drawInteriorWithFrame:(NSRect)frame inView:(id)view
{
    for (NSInteger index = 0; index < self.segmentCount; index++) {
        [self drawSegment:index inFrame:frame withView:view];
        if (index + 1 < self.segmentCount) {
            NSRect rect = [self rectForSegment:index inFrame:frame];
            [[NSColor grayColor] setFill];
            NSRectFill(NSMakeRect(NSMaxX(rect) - 0.5, NSMinY(rect) + 2.0,
                                  1.0, fmax(0.0, NSHeight(rect) - 4.0)));
        }
    }
    // TODO: Match Aqua/toolbar bezel metrics for each Tahoe segmented style.
}
- (id)accessibilityRoleAttribute
{ return _seFlags.style == 5 ? @"AXTabGroup" : @"AXRadioGroup"; }
- (id)accessibilityValueAttribute
{ return _selectedSegment < 0 ? @"" : [self labelForSegment:_selectedSegment]; }
- (NSArray *)accessibilityChildrenAttribute
{
    NSMutableArray *children = [NSMutableArray arrayWithCapacity:_segmentItems.count];
    for (NSInteger index = 0; index < self.segmentCount; ++index) {
        PearsSegmentedCellItem *item = PearsSegmentAt(self, index);
        NSAccessibilityElement *child = [NSAccessibilityElement
            accessibilityElementWithRole:_seFlags.style == 5 ? @"AXTab" :
                NSAccessibilityRadioButtonRole
            frame:[self rectForSegment:index inFrame:_lastBounds]
            label:item->label ?: @"" parent:self];
        child.accessibilitySelected = item->selected;
        child.accessibilityElement = item->enabled;
        [children addObject:child];
    }
    return children;
}
- (NSArray *)accessibilitySelectedChildrenAttribute
{
    NSMutableArray *selected = [NSMutableArray array];
    for (id child in [self accessibilityChildrenAttribute])
        if ([child isAccessibilitySelected]) [selected addObject:child];
    return selected;
}

@end
