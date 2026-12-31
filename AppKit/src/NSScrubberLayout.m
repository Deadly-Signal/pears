// SPDX-License-Identifier: MIT
#import <AppKit/NSScrubber.h>
#import <AppKit/NSScrubberOutlineSelectionOverlayView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSCoder.h>
#import <objc/runtime.h>
#include <math.h>

static char PearsScrubberLayoutOwnerKey;
static char PearsScrubberFlowDynamicKey;
static char PearsScrubberLayoutPreparedKey;
static char PearsScrubberSelectionViewClassKey;
static char PearsScrubberSelectionTintKey;
static char PearsScrubberSelectionShowsHighlightKey;

@interface PearsScrubberLayoutOwner : NSObject
@property (nonatomic, weak) NSScrubber *scrubber;
@end
@implementation PearsScrubberLayoutOwner
@end

@implementation NSScrubberLayoutAttributes
+ (instancetype)layoutAttributesForItemAtIndex:(NSInteger)index
{
    NSScrubberLayoutAttributes *attributes = [[self alloc] init];
    attributes.itemIndex = index;
    attributes.alpha = 1.0;
    return attributes;
}
- (NSInteger)itemIndex { return _itemIndex; }
- (void)setItemIndex:(NSInteger)value { _itemIndex = value; }
- (NSRect)frame { return _frame; }
- (void)setFrame:(NSRect)value { _frame = value; }
- (double)alpha { return _alpha; }
- (void)setAlpha:(double)value { _alpha = isfinite(value) ? fmax(0.0, fmin(1.0, value)) : 0.0; }
- (BOOL)escapesFromScrollView { return _escapes != 0; }
- (void)setEscapesFromScrollView:(BOOL)value { _escapes = value != NO; }
- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    NSScrubberLayoutAttributes *copy = [[[self class] alloc] init];
    copy.itemIndex = _itemIndex;
    copy.frame = _frame;
    copy.alpha = _alpha;
    copy.escapesFromScrollView = _escapes;
    return copy;
}
- (BOOL)isEqual:(id)object
{
    if (object == self)
        return YES;
    if (![object isKindOfClass:[NSScrubberLayoutAttributes class]])
        return NO;
    NSScrubberLayoutAttributes *other = object;
    return _itemIndex == other.itemIndex &&
           NSEqualRects(_frame, other.frame) && _alpha == other.alpha &&
           _escapes == other.escapesFromScrollView;
}
- (NSUInteger)hash
{
    return (NSUInteger)_itemIndex ^ (NSUInteger)_frame.origin.x ^
           ((NSUInteger)_frame.origin.y << 1) ^ (NSUInteger)(_alpha * 65535.0);
}
- (NSString *)description
{
    return [NSString stringWithFormat:@"<%@: %p item=%ld frame=%@ alpha=%.3f>",
            NSStringFromClass([self class]), self, (long)_itemIndex,
            NSStringFromRect(_frame), _alpha];
}
@end

@implementation NSScrubberLayout
+ (Class)layoutAttributesClass { return [NSScrubberLayoutAttributes class]; }
- (NSScrubber *)scrubber
{
    PearsScrubberLayoutOwner *owner =
        objc_getAssociatedObject(self, &PearsScrubberLayoutOwnerKey);
    return owner.scrubber;
}
- (void)_setScrubber:(NSScrubber *)scrubber
{
    PearsScrubberLayoutOwner *owner =
        objc_getAssociatedObject(self, &PearsScrubberLayoutOwnerKey);
    if (owner == nil) {
        owner = [[PearsScrubberLayoutOwner alloc] init];
        objc_setAssociatedObject(self, &PearsScrubberLayoutOwnerKey, owner,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    owner.scrubber = scrubber;
    [self invalidateLayout];
}
- (NSRect)visibleRect { return self.scrubber.bounds; }
- (NSSize)scrubberContentSize { return self.visibleRect.size; }
- (NSInteger)numberOfItems { return self.scrubber.numberOfItems; }
- (instancetype)initWithCoder:(NSCoder *)coder
{
    (void)coder;
    return [self init];
}
- (void)encodeWithCoder:(NSCoder *)coder
{
    (void)coder;
}
- (NSScrubberLayoutAttributes *)layoutAttributesForItemAtIndex:(NSInteger)index
{
    (void)index;
    return nil;
}
- (NSArray *)layoutAttributesForItemsInRect:(NSRect)rect
{
    NSMutableArray *result = [[NSMutableArray alloc] init];
    NSInteger count = self.numberOfItems;
    for (NSInteger index = 0; index < count; ++index) {
        NSScrubberLayoutAttributes *attributes = [self layoutAttributesForItemAtIndex:index];
        if (attributes != nil && NSIntersectsRect(rect, attributes.frame))
            [result addObject:attributes];
    }
    return result;
}
- (void)prepareLayout
{
    _dirty = 0;
}
- (void)_prepareLayoutIfNeeded
{
    if (_dirty || ![objc_getAssociatedObject(self, &PearsScrubberLayoutPreparedKey) boolValue]) {
        [self prepareLayout];
        objc_setAssociatedObject(self, &PearsScrubberLayoutPreparedKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}
- (void)invalidateLayout
{
    _dirty = 1;
    objc_setAssociatedObject(self, &PearsScrubberLayoutPreparedKey, nil,
                             OBJC_ASSOCIATION_ASSIGN);
    [self.scrubber setNeedsLayout:YES];
}
- (signed char)shouldInvalidateLayoutForSelectionChange { return 0; }
- (signed char)shouldInvalidateLayoutForHighlightChange { return 0; }
- (signed char)automaticallyMirrorsInRightToLeftLayout { return 1; }
- (BOOL)shouldInvalidateLayoutForChangeFromVisibleRect:(NSRect)oldRect
                                           toVisibleRect:(NSRect)newRect
{
    return !NSEqualRects(oldRect, newRect);
}
@end

@implementation NSScrubberFlowLayout
- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _itemSpacing = 0.0;
        _itemSize = NSMakeSize(50.0, 50.0);
    }
    return self;
}
- (double)itemSpacing { return _itemSpacing; }
- (void)setItemSpacing:(double)value
{
    double spacing = isfinite(value) ? fmax(0.0, value) : 0.0;
    if (_itemSpacing != spacing) {
        _itemSpacing = spacing;
        [self invalidateLayout];
    }
}
- (NSSize)itemSize { return _itemSize; }
- (void)setItemSize:(NSSize)value
{
    NSSize size = NSMakeSize(isfinite(value.width) ? fmax(0.0, value.width) : 0.0,
                             isfinite(value.height) ? fmax(0.0, value.height) : 0.0);
    if (!NSEqualSizes(_itemSize, size)) {
        _itemSize = size;
        [self invalidateLayout];
    }
}
- (signed char)dynamicSizes
{
    return [objc_getAssociatedObject(self, &PearsScrubberFlowDynamicKey) boolValue];
}
- (void)setDynamicSizes:(signed char)value
{
    objc_setAssociatedObject(self, &PearsScrubberFlowDynamicKey, @(value != 0),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self invalidateLayout];
}
- (NSSize)scrubberContentSize
{
    NSUInteger count = (NSUInteger)MAX(0, self.numberOfItems);
    double width = 0.0;
    double height = _itemSize.height;
    if (self.dynamicSizes) {
        for (NSUInteger index = 0; index < count; ++index) {
            NSView *itemView = [self.scrubber itemViewForItemAtIndex:(NSInteger)index];
            NSSize size = itemView.frame.size;
            double itemWidth = isfinite(size.width) && size.width > 0.0
                ? size.width : _itemSize.width;
            double itemHeight = isfinite(size.height) && size.height > 0.0
                ? size.height : _itemSize.height;
            width += itemWidth;
            if (itemHeight > height)
                height = itemHeight;
        }
        if (count > 1)
            width += (double)(count - 1) * _itemSpacing;
    } else {
        width = count == 0 ? 0.0 :
            (double)count * _itemSize.width + (double)(count - 1) * _itemSpacing;
    }
    return NSMakeSize(width, MAX(self.visibleRect.size.height, height));
}
- (NSScrubberLayoutAttributes *)layoutAttributesForItemAtIndex:(NSInteger)index
{
    if (index < 0 || index >= self.numberOfItems)
        return nil;
    NSSize itemSize = _itemSize;
    if (self.dynamicSizes) {
        NSView *itemView = [self.scrubber itemViewForItemAtIndex:index];
        if (itemView != nil) {
            NSSize measuredSize = itemView.frame.size;
            if (isfinite(measuredSize.width) && measuredSize.width > 0.0)
                itemSize.width = measuredSize.width;
            if (isfinite(measuredSize.height) && measuredSize.height > 0.0)
                itemSize.height = measuredSize.height;
        }
    }
    NSScrubberLayoutAttributes *attributes =
        [NSScrubberLayoutAttributes layoutAttributesForItemAtIndex:index];
    double originX = (double)index * (_itemSize.width + _itemSpacing);
    if (self.dynamicSizes) {
        originX = 0.0;
        for (NSInteger previous = 0; previous < index; ++previous) {
            NSView *itemView = [self.scrubber itemViewForItemAtIndex:previous];
            double previousWidth = itemView.frame.size.width;
            if (!isfinite(previousWidth) || previousWidth <= 0.0)
                previousWidth = _itemSize.width;
            originX += previousWidth + _itemSpacing;
        }
    }
    attributes.frame = NSMakeRect(originX, 0.0, itemSize.width,
                                  MAX(itemSize.height, self.visibleRect.size.height));
    return attributes;
}
@end

@implementation NSScrubberProportionalLayout
- (instancetype)init { return [self initWithNumberOfVisibleItems:5]; }
- (instancetype)initWithNumberOfVisibleItems:(NSInteger)items
{
    self = [super init];
    if (self != nil)
        _numberOfVisibleItems = MAX(1, items);
    return self;
}
- (NSInteger)numberOfVisibleItems { return _numberOfVisibleItems; }
- (void)setNumberOfVisibleItems:(NSInteger)value
{
    NSInteger count = MAX(1, value);
    if (_numberOfVisibleItems != count) {
        _numberOfVisibleItems = count;
        [self invalidateLayout];
    }
}
- (double)itemWidth
{
    return self.visibleRect.size.width / (double)MAX(1, _numberOfVisibleItems);
}
- (NSSize)scrubberContentSize
{
    return NSMakeSize((double)MAX(0, self.numberOfItems) * self.itemWidth,
                      self.visibleRect.size.height);
}
- (NSScrubberLayoutAttributes *)layoutAttributesForItemAtIndex:(NSInteger)index
{
    if (index < 0 || index >= self.numberOfItems)
        return nil;
    double width = self.itemWidth;
    NSScrubberLayoutAttributes *attributes =
        [NSScrubberLayoutAttributes layoutAttributesForItemAtIndex:index];
    attributes.frame = NSMakeRect((double)index * width, 0.0, width,
                                  self.visibleRect.size.height);
    return attributes;
}
@end

@implementation NSScrubberSelectionStyle
+ (instancetype)selectionStyleWithViewClass:(Class)viewClass
{
    NSScrubberSelectionStyle *style = [[self alloc] init];
    objc_setAssociatedObject(style, &PearsScrubberSelectionViewClassKey,
                             viewClass, OBJC_ASSOCIATION_ASSIGN);
    return style;
}
+ (instancetype)roundedBackgroundStyle { return [self selectionStyleWithViewClass:[NSScrubberSelectionView class]]; }
+ (instancetype)roundedBackgroundStyleWithTintColor:(NSColor *)color
{
    NSScrubberSelectionStyle *style = [self roundedBackgroundStyle];
    objc_setAssociatedObject(style, &PearsScrubberSelectionTintKey, color,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return style;
}
+ (instancetype)outlineOverlayStyle
{
    return [self selectionStyleWithViewClass:[NSScrubberOutlineSelectionOverlayView class]];
}
+ (instancetype)nonHighlightingOutlineOverlayStyle
{
    NSScrubberSelectionStyle *style =
        [self selectionStyleWithViewClass:[NSScrubberOutlineSelectionOverlayView class]];
    objc_setAssociatedObject(style, &PearsScrubberSelectionShowsHighlightKey, @NO,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return style;
}
- (NSScrubberSelectionView *)makeSelectionView
{
    Class viewClass = objc_getAssociatedObject(self, &PearsScrubberSelectionViewClassKey);
    if (viewClass == Nil)
        viewClass = [NSScrubberSelectionView class];
    NSScrubberSelectionView *view = [[viewClass alloc] initWithFrame:NSZeroRect];
    id showsHighlight = objc_getAssociatedObject(self, &PearsScrubberSelectionShowsHighlightKey);
    if ([view isKindOfClass:[NSScrubberOutlineSelectionOverlayView class]] && showsHighlight != nil)
        [(NSScrubberOutlineSelectionOverlayView *)view setShowsHighlight:[showsHighlight boolValue]];
    return view;
}
- (void)encodeWithCoder:(NSCoder *)coder
{
    Class viewClass = objc_getAssociatedObject(self, &PearsScrubberSelectionViewClassKey);
    [coder encodeObject:viewClass == Nil ? nil : NSStringFromClass(viewClass) forKey:@"viewClass"];
    [coder encodeObject:objc_getAssociatedObject(self, &PearsScrubberSelectionTintKey)
                 forKey:@"tintColor"];
}
- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [super init];
    if (self != nil) {
        NSString *name = [coder decodeObjectForKey:@"viewClass"];
        Class viewClass = name == nil ? Nil : NSClassFromString(name);
        objc_setAssociatedObject(self, &PearsScrubberSelectionViewClassKey, viewClass,
                                 OBJC_ASSOCIATION_ASSIGN);
        objc_setAssociatedObject(self, &PearsScrubberSelectionTintKey,
                                 [coder decodeObjectForKey:@"tintColor"],
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}
@end
