// SPDX-License-Identifier: MIT
#import <AppKit/NSTableHeaderCell.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char PearsHeaderSortableKey;
static char PearsHeaderShowsIndicatorKey;
static char PearsHeaderAscendingKey;
static char PearsHeaderPriorityKey;
static char PearsHeaderHighlightKey;

@implementation NSTableHeaderCell

- (void)_setSortable:(signed char)sortable
{
    objc_setAssociatedObject(self, &PearsHeaderSortableKey,
                             @(sortable != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (!sortable)
        [self _setSortable:0 showSortIndicator:0 ascending:1 priority:0
          highlightForSort:0];
}

- (void)_setSortable:(signed char)sortable
   showSortIndicator:(signed char)show
           ascending:(signed char)ascending
            priority:(long long)priority
     highlightForSort:(signed char)highlight
{
    objc_setAssociatedObject(self, &PearsHeaderSortableKey,
                             @(sortable != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsHeaderShowsIndicatorKey,
                             @(sortable && show), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsHeaderAscendingKey,
                             @(ascending != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsHeaderPriorityKey,
                             @(priority), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsHeaderHighlightKey,
                             @(highlight != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (signed char)_shouldLeaveSpaceForSortIndicator
{
    return [objc_getAssociatedObject(self, &PearsHeaderSortableKey) boolValue];
}

- (signed char)_shouldShowHighlightForSort
{
    return [objc_getAssociatedObject(self, &PearsHeaderHighlightKey) boolValue];
}

- (struct CGRect)sortIndicatorRectForBounds:(struct CGRect)bounds
{
    // TODO: Match Tahoe's RTL-aware indicator geometry and cell metrics.
    if (![objc_getAssociatedObject(self, &PearsHeaderShowsIndicatorKey) boolValue])
        return (struct CGRect){{bounds.origin.x + bounds.size.width,
                                bounds.origin.y}, {0.0, 0.0}};
    double side = bounds.size.height < 12.0 ? bounds.size.height : 12.0;
    return (struct CGRect){{bounds.origin.x + bounds.size.width - side,
                            bounds.origin.y + (bounds.size.height - side) / 2.0},
                           {side, side}};
}

- (void)drawSortIndicatorWithFrame:(struct CGRect)frame
                            inView:(id)view
                         ascending:(signed char)ascending
                          priority:(long long)priority
{
    (void)frame;
    (void)view;
    (void)ascending;
    (void)priority;
    // TODO: Draw the Tahoe sort glyph with the current appearance and priority.
}

@end
