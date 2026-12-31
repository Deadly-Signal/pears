// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarColorListPickerScrubberLayout.h>
#import <Foundation/NSArray.h>

@implementation NSTouchBarColorListPickerScrubberLayout
- (instancetype)init {
    if ((self = [super init])) { _itemHeight = 28; _selectedItemHeight = 36; _highlightedItemHeight = 32; }
    return self;
}
+ (Class)layoutAttributesClass { return [NSTouchBarColorListPickerScrubberLayoutAttributes class]; }
- (double)itemHeight { return _itemHeight; }
- (void)setItemHeight:(double)value { _itemHeight = value < 0 ? 0 : value; [self invalidateLayout]; }
- (double)selectedItemHeight { return _selectedItemHeight; }
- (void)setSelectedItemHeight:(double)value { _selectedItemHeight = value < 0 ? 0 : value; [self invalidateLayout]; }
- (double)highlightedItemHeight { return _highlightedItemHeight; }
- (void)setHighlightedItemHeight:(double)value { _highlightedItemHeight = value < 0 ? 0 : value; [self invalidateLayout]; }
- (NSSize)scrubberContentSize {
    NSInteger count = [self numberOfItems];
    double width = self.scrubber != nil ? self.scrubber.bounds.size.width : 0;
    return NSMakeSize(width, count > 0 ? MAX(_itemHeight, MAX(_selectedItemHeight, _highlightedItemHeight)) : 0);
}
- (NSScrubberLayoutAttributes *)layoutAttributesForItemAtIndex:(NSInteger)index {
    NSTouchBarColorListPickerScrubberLayoutAttributes *attributes =
        [NSTouchBarColorListPickerScrubberLayoutAttributes layoutAttributesForItemAtIndex:index];
    double width = self.scrubber != nil ? self.scrubber.bounds.size.width : 0;
    NSInteger count = [self numberOfItems];
    attributes.frame = NSMakeRect((double)index * width, 0, width,
        index == (self.scrubber != nil ? self.scrubber.selectedIndex : -1) ? _selectedItemHeight : _itemHeight);
    attributes.isLeftmostItem = index == 0;
    attributes.isRightmostItem = count > 0 && index == count - 1;
    return attributes;
}
- (NSArray *)layoutAttributesForItemsInRect:(NSRect)rect {
    NSMutableArray *result = [[NSMutableArray alloc] init];
    NSInteger count = [self numberOfItems];
    double width = self.scrubber != nil ? self.scrubber.bounds.size.width : 0;
    NSInteger first = width > 0 ? MAX(0, (NSInteger)floor(NSMinX(rect) / width)) : 0;
    NSInteger last = width > 0 ? MIN(count - 1, (NSInteger)floor(NSMaxX(rect) / width)) : count - 1;
    for (NSInteger index = first; index <= last && index < count; index++)
        [result addObject:[self layoutAttributesForItemAtIndex:index]];
    return result;
}
- (BOOL)shouldInvalidateLayoutForSelectionChange { return YES; }
- (BOOL)shouldInvalidateLayoutForHighlightChange { return YES; }
@end

@implementation NSTouchBarColorListPickerScrubberLayoutAttributes
- (BOOL)isLeftmostItem { return _isLeftmostItem; }
- (void)setIsLeftmostItem:(BOOL)value { _isLeftmostItem = value; }
- (BOOL)isRightmostItem { return _isRightmostItem; }
- (void)setIsRightmostItem:(BOOL)value { _isRightmostItem = value; }
- (id)copyWithZone:(NSZone *)zone {
    NSTouchBarColorListPickerScrubberLayoutAttributes *copy = [super copyWithZone:zone];
    copy.isLeftmostItem = _isLeftmostItem;
    copy.isRightmostItem = _isRightmostItem;
    return copy;
}
- (BOOL)isEqual:(id)object {
    if (![super isEqual:object]) return NO;
    return [object isKindOfClass:[NSTouchBarColorListPickerScrubberLayoutAttributes class]] &&
        _isLeftmostItem == [object isLeftmostItem] && _isRightmostItem == [object isRightmostItem];
}
- (NSString *)description {
    return [NSString stringWithFormat:@"%@ left=%d right=%d", [super description],
            (int)_isLeftmostItem, (int)_isRightmostItem];
}
@end
