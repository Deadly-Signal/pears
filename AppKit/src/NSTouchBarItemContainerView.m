// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarItemContainerView.h>
#import <objc/runtime.h>
static char PBCompressionItem;
@implementation NSTouchBarItemContainerView
+ (BOOL)clipsToBounds { return YES; }
- (void)setTouchBarItem:(NSTouchBarItem *)item { _touchBarItem = item; _itemView = item.view; [self layout]; }
- (NSTouchBarItem *)touchBarItem { return _touchBarItem; }
- (void)setIsInCustomizationPalette:(signed char)value { _isInCustomizationPalette = value; [self layout]; }
- (signed char)isInCustomizationPalette { return _isInCustomizationPalette; }
- (void)setPriorityIndex:(long long)value { _priorityIndex = value; }
- (long long)priorityIndex { return _priorityIndex; }
- (void)setCompressionItemContainingItem:(id)value { objc_setAssociatedObject(self, &PBCompressionItem, value, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (id)compressionItemContainingItem { return objc_getAssociatedObject(self, &PBCompressionItem); }
- (void)setLayoutDelegate:(id)value { _layoutDelegate = value; }
- (id)layoutDelegate { return _layoutDelegate; }
- (void)setForcesReducedMetricsCompression:(signed char)value { _forcesReducedMetricsCompression = value; }
- (signed char)forcesReducedMetricsCompression { return _forcesReducedMetricsCompression; }
- (NSSize)minSize { return _minSize; }
- (NSSize)maxSize { return _maxSize.width == 0.0 && _maxSize.height == 0.0 ? NSMakeSize(CGFLOAT_MAX, CGFLOAT_MAX) : _maxSize; }
- (signed char)isSpace { return _isSpace; }
- (NSSize)preferredSize { return _preferredSize; }
- (NSSize)contentClippingSize { return self.preferredSize; }
- (NSSize)compressedMinSize { return self.minSize; }
- (unsigned long long)itemPosition { return _priorityIndex < 0 ? 0 : (unsigned long long)_priorityIndex; }
- (double)preferredZOrder { return [_touchBarItem respondsToSelector:@selector(preferredZOrder)] ? [(id)_touchBarItem preferredZOrder] : 0.0; }
- (double)preferredTrailingPosition { return 0.0; }
- (signed char)participatesInOverflow { return 1; }
- (signed char)isTitle { return 0; }
- (NSSize)sizeThatFitsProposedLayoutSize:(NSSize)size {
    NSSize fit = _itemView ? [_itemView fittingSize] : NSZeroSize;
    if (fit.width <= 0.0) fit.width = size.width;
    if (fit.height <= 0.0) fit.height = size.height;
    return fit;
}
- (void)layout {
    // TODO: Refresh automatically when NSTouchBarItem.view becomes KVO-observable.
    if (_isMeasuringView) return;
    _isMeasuringView = 1;
    _itemView = _touchBarItem.view;
    _preferredSize = _itemView ? [_itemView fittingSize] : NSZeroSize;
    _minSize = _preferredSize;
    _maxSize = _preferredSize.width == 0.0 && _preferredSize.height == 0.0
        ? NSMakeSize(CGFLOAT_MAX, CGFLOAT_MAX) : _preferredSize;
    if (_itemView != nil && _itemView.superview != self) [self addSubview:_itemView];
    if (_itemView != nil) _itemView.frame = self.bounds;
    [super layout];
    _isMeasuringView = 0;
}
@end
