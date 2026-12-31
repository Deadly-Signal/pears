// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSScrubber.h>
@interface NSTouchBarColorListPickerScrubberLayout : NSScrubberLayout {
    double _itemHeight, _selectedItemHeight, _highlightedItemHeight;
}
@property double itemHeight;
@property double selectedItemHeight;
@property double highlightedItemHeight;
- (NSSize)scrubberContentSize;
- (BOOL)shouldInvalidateLayoutForSelectionChange;
- (BOOL)shouldInvalidateLayoutForHighlightChange;
@end
@interface NSTouchBarColorListPickerScrubberLayoutAttributes : NSScrubberLayoutAttributes {
    signed char _isLeftmostItem, _isRightmostItem;
}
@property signed char isLeftmostItem;
@property signed char isRightmostItem;
@end
