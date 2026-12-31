// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSTextFieldCell.h>
#import <Foundation/NSGeometry.h>

// Tahoe x86-64 schema 9 reports NSTextFieldCell as the superclass and no
// NSTableHeaderCell-owned ivars (instance start/size: 241/241).
@interface NSTableHeaderCell : NSTextFieldCell
- (void)_setIndicatorImage:(id)image;
- (id)_indicatorImage;
- (void)_setSortable:(signed char)sortable;
- (void)_setSortable:(signed char)sortable
   showSortIndicator:(signed char)show
           ascending:(signed char)ascending
            priority:(long long)priority
     highlightForSort:(signed char)highlight;
- (signed char)_shouldLeaveSpaceForSortIndicator;
- (signed char)_shouldShowHighlightForSort;
- (signed char)_useRTL;
- (struct CGRect)drawingRectForBounds:(struct CGRect)bounds;
- (struct CGRect)sortIndicatorRectForBounds:(struct CGRect)bounds;
- (void)drawSortIndicatorWithFrame:(struct CGRect)frame
                            inView:(id)view
                         ascending:(signed char)ascending
                          priority:(long long)priority;
- (BOOL)isOpaque;
@end
