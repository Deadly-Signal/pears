// SPDX-License-Identifier: MIT
#pragma once

#define PEARS_NSView_BACKGROUND_COLOR_SHADOWED 1
#import <AppKit/NSColorSwatchScrubberItemView.h>
#import <AppKit/NSView.h>
#undef PEARS_NSView_BACKGROUND_COLOR_SHADOWED
#import <Foundation/NSIndexSet.h>

@class NSColor, NSCoder, NSImage, NSImageView, NSTextField;
@class NSArray, NSString;
@class NSScrubber, NSScrubberLayout, NSScrubberLayoutAttributes;
@class NSScrubberSelectionStyle, NSScrubberSelectionView;

@protocol NSScrubberDataSource <NSObject>
- (NSInteger)numberOfItemsForScrubber:(NSScrubber *)scrubber;
- (NSScrubberItemView *)scrubber:(NSScrubber *)scrubber
                 viewForItemAtIndex:(NSInteger)index;
@end

@protocol NSScrubberDelegate <NSObject>
@optional
- (void)scrubber:(NSScrubber *)scrubber didSelectItemAtIndex:(NSInteger)index;
- (void)scrubber:(NSScrubber *)scrubber didHighlightItemAtIndex:(NSInteger)index;
- (void)scrubber:(NSScrubber *)scrubber didChangeVisibleRange:(NSRange)range;
- (void)didBeginInteractingWithScrubber:(NSScrubber *)scrubber;
- (void)didCancelInteractingWithScrubber:(NSScrubber *)scrubber;
- (void)didFinishInteractingWithScrubber:(NSScrubber *)scrubber;
@end

@interface NSScrubber : NSView {
@private
    unsigned char _tahoeSuperclassAlignmentGap[4];
    id _dividerLeft;
    id _dividerRight;
    __weak id _delegate;
    __weak id _dataSource;
    id _tx;
    id _scrollView;
    NSView *_translationView;
    id _scrubGestureRecognizer;
    id _scrollGestureRecognizer;
    id _pressGestureRecognizer;
    signed char _showsArrowButtons;
    id _arrowLeft;
    id _arrowRight;
    NSView *_backgroundView;
    NSColor *_scrubberBackgroundColor;
    long long _itemAlignment;
    long long _mode;
    id _autoscrollLink;
    NSPoint _autoscrollEffectivePoint;
    double _autoscrollRatio;
    double _autoscrollVelocity;
    double _autoscrollBasis;
    unsigned int _isInteracting : 1;
    unsigned int _isMovingSelection : 1;
    unsigned int _continuous : 1;
    unsigned int _ignoresTouches : 1;
    unsigned int _trackingChangedItem : 1;
    unsigned int _reservedFlags : 27;
}
@property (nonatomic, weak) id<NSScrubberDataSource> dataSource;
@property (nonatomic, weak) id<NSScrubberDelegate> delegate;
@property (nonatomic, retain) NSScrubberLayout *scrubberLayout;
@property (nonatomic, readonly) NSInteger numberOfItems;
@property (nonatomic) NSInteger selectedIndex;
@property (nonatomic) NSInteger selectedItemIndex;
@property (nonatomic, readonly) NSInteger highlightedIndex;
@property (nonatomic) NSInteger selectionIndex;
@property (nonatomic) NSInteger mode;
@property (nonatomic) NSInteger itemAlignment;
@property (nonatomic, getter=isContinuous) signed char continuous;
@property (nonatomic) signed char floatsSelectionViews;
@property (nonatomic, retain) NSScrubberSelectionStyle *selectionStyle;
@property (nonatomic, retain) NSScrubberSelectionStyle *selectionBackgroundStyle;
@property (nonatomic, retain) NSScrubberSelectionStyle *selectionOverlayStyle;
@property (nonatomic) signed char showsArrowButtons;
@property (nonatomic) signed char showsAdditionalContentIndicators;
@property (nonatomic, copy) NSColor *backgroundColor;
@property (nonatomic, retain) NSView *backgroundView;
- (instancetype)initWithFrame:(NSRect)frame scrubberLayout:(NSScrubberLayout *)layout;
- (void)reloadData;
- (NSScrubberItemView *)itemViewForItemAtIndex:(NSInteger)index;
- (void)insertItemAtIndex:(NSInteger)index;
- (void)insertItemsAtIndexes:(NSIndexSet *)indexes;
- (void)removeItemAtIndex:(NSInteger)index;
- (void)removeItemsAtIndexes:(NSIndexSet *)indexes;
- (void)reloadItemAtIndex:(NSInteger)index;
- (void)reloadItemsAtIndexes:(NSIndexSet *)indexes;
- (void)scrollItemAtIndex:(NSInteger)index toAlignment:(NSInteger)alignment;
- (void)scrollItemAtIndex:(NSInteger)index toAlignment:(NSInteger)alignment animated:(signed char)animated;
- (void)moveLeft:(id)sender;
- (void)moveRight:(id)sender;
- (void)moveUp:(id)sender;
- (void)moveDown:(id)sender;
- (void)mouseDown:(id)event;
- (void)layout;
- (void)setSelectedIndex:(NSInteger)index animated:(signed char)animated;
- (id)accessibilityRoleAttribute;
- (id)accessibilityChildrenAttribute;
- (id)accessibilitySelectedChildrenAttribute;
- (id)accessibilityVisibleChildrenAttribute;
- (BOOL)accessibilityIsIgnored;
@end

@interface NSScrubberLayoutAttributes : NSObject <NSCopying> {
@private
    NSInteger _itemIndex;
    NSRect _frame;
    double _alpha;
    unsigned int _escapes : 1;
    unsigned int _reservedLayoutAttributeFlags : 31;
}
@property (nonatomic) NSInteger itemIndex;
@property (nonatomic) NSRect frame;
@property (nonatomic) double alpha;
@property (nonatomic) BOOL escapesFromScrollView;
+ (instancetype)layoutAttributesForItemAtIndex:(NSInteger)index;
@end

@interface NSScrubberLayout : NSObject <NSCoding> {
@private
    id _private;
    unsigned int _dirty : 1;
    unsigned int _reservedFlags : 31;
}
@property (nonatomic, readonly, weak) NSScrubber *scrubber;
@property (nonatomic, readonly) NSRect visibleRect;
@property (nonatomic, readonly) NSSize scrubberContentSize;
@property (nonatomic, readonly) signed char shouldInvalidateLayoutForSelectionChange;
@property (nonatomic, readonly) signed char shouldInvalidateLayoutForHighlightChange;
@property (nonatomic, readonly) signed char automaticallyMirrorsInRightToLeftLayout;
+ (Class)layoutAttributesClass;
- (NSInteger)numberOfItems;
- (NSScrubberLayoutAttributes *)layoutAttributesForItemAtIndex:(NSInteger)index;
- (NSArray *)layoutAttributesForItemsInRect:(NSRect)rect;
- (void)prepareLayout;
- (instancetype)initWithCoder:(NSCoder *)coder;
- (void)encodeWithCoder:(NSCoder *)coder;
- (void)invalidateLayout;
- (BOOL)shouldInvalidateLayoutForChangeFromVisibleRect:(NSRect)oldRect toVisibleRect:(NSRect)newRect;
- (void)_setScrubber:(NSScrubber *)scrubber;
- (void)_prepareLayoutIfNeeded;
@end

@interface NSScrubberFlowLayout : NSScrubberLayout {
@private
    id _support;
    double _itemSpacing;
    NSSize _itemSize;
}
@property (nonatomic) double itemSpacing;
@property (nonatomic) NSSize itemSize;
- (signed char)dynamicSizes;
- (void)setDynamicSizes:(signed char)value;
@end

@interface NSScrubberProportionalLayout : NSScrubberLayout {
@private
    NSInteger _numberOfVisibleItems;
}
@property (nonatomic) NSInteger numberOfVisibleItems;
- (instancetype)initWithNumberOfVisibleItems:(NSInteger)items;
- (double)itemWidth;
@end

@interface NSScrubberSelectionStyle : NSObject <NSCoding>
+ (instancetype)roundedBackgroundStyle;
+ (instancetype)roundedBackgroundStyleWithTintColor:(NSColor *)color;
+ (instancetype)outlineOverlayStyle;
+ (instancetype)nonHighlightingOutlineOverlayStyle;
+ (instancetype)selectionStyleWithViewClass:(Class)viewClass;
- (NSScrubberSelectionView *)makeSelectionView;
@end

@interface NSScrubberSelectionView : NSScrubberArrangedView
@end

@interface NSScrubberTextItemView : NSScrubberItemView {
@private
    NSTextField *_textField;
}
@property (nonatomic, readonly) NSTextField *textField;
@property (nonatomic, copy) NSString *title;
@end

@interface NSScrubberImageItemView : NSScrubberItemView {
@private
    NSImageView *_imageView;
    NSUInteger _alignment;
}
@property (nonatomic, readonly) NSImageView *imageView;
@property (nonatomic, copy) NSImage *image;
@property (nonatomic) NSUInteger imageAlignment;
@end
