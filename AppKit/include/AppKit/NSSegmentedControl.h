// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>

@class NSMenu;

// Tahoe 26 x86-64 adds one pointer at 0x258 to NSControl's 0x258-byte base.
// Segment state is kept in _scAux so the subclass adds no extra ABI storage.
// Segment indices are zero-based; out-of-range per-segment operations are
// ignored (getters return their empty/default value). Labels and tooltips are
// copied; images and menus are retained. A width of zero requests natural size.
@interface NSSegmentedControl : NSControl {
@package
    id _scAux;
}

+ (instancetype)segmentedControlWithLabels:(NSArray *)labels
                              trackingMode:(unsigned long long)mode
                                    target:(id)target
                                    action:(SEL)action;
+ (instancetype)segmentedControlWithImages:(NSArray *)images
                              trackingMode:(unsigned long long)mode
                                    target:(id)target
                                    action:(SEL)action;
@property (nonatomic) long long segmentCount;
@property (nonatomic) long long selectedSegment;
- (NSRect)rectForSegment:(long long)segment;
- (void)insertSegmentWithLabel:(NSString *)label atIndex:(long long)segment
                       animated:(signed char)animated;
- (void)removeSegmentAtIndex:(long long)segment animated:(signed char)animated;
@property (nonatomic) long long segmentStyle;
@property (nonatomic, getter=isSpringLoaded) signed char springLoaded;
@property (nonatomic) unsigned long long trackingMode;
@property (nonatomic) long long segmentDistribution;
@property (nonatomic, getter=hidesUnselectedLabelsWhenNecessary)
    signed char hidesUnselectedLabelsWhenNecessary;
@property (nonatomic, readonly) double doubleValueForSelectedSegment;
@property (nonatomic, copy) NSColor *selectedSegmentBezelColor;
@property (nonatomic, readonly) long long indexOfSelectedItem;
@property (nonatomic, readonly) long long selectedTag;
- (NSString *)labelForSegment:(long long)segment;
- (void)setLabel:(NSString *)label forSegment:(long long)segment;
- (NSImage *)imageForSegment:(long long)segment;
- (void)setImage:(NSImage *)image forSegment:(long long)segment;
- (NSImage *)alternateImageForSegment:(long long)segment;
- (void)setAlternateImage:(NSImage *)image forSegment:(long long)segment;
- (long long)alignmentForSegment:(long long)segment;
- (void)setAlignment:(long long)alignment forSegment:(long long)segment;
- (unsigned long long)imageScalingForSegment:(long long)segment;
- (void)setImageScaling:(unsigned long long)scaling forSegment:(long long)segment;
- (signed char)showsMenuIndicatorForSegment:(long long)segment;
- (void)setShowsMenuIndicator:(signed char)shows forSegment:(long long)segment;
- (void)setAccessibilityIdentifier:(NSString *)identifier forSegment:(long long)segment;
- (void)setAccessibilityLabel:(NSString *)label forSegment:(long long)segment;
- (void)setAccessibilityUserInputLabels:(NSArray *)labels forSegment:(long long)segment;
- (signed char)isSelectedForSegment:(long long)segment;
- (void)setSelected:(signed char)selected forSegment:(long long)segment;
- (signed char)isEnabledForSegment:(long long)segment;
- (void)setEnabled:(signed char)enabled forSegment:(long long)segment;
- (long long)tagForSegment:(long long)segment;
- (void)setTag:(long long)tag forSegment:(long long)segment;
- (void)setWidth:(double)width forSegment:(long long)segment;
- (double)widthForSegment:(long long)segment;
- (void)setToolTip:(NSString *)tip forSegment:(long long)segment;
- (NSString *)toolTipForSegment:(long long)segment;
- (void)setMenu:(NSMenu *)menu forSegment:(long long)segment;
- (NSMenu *)menuForSegment:(long long)segment;
- (signed char)selectSegmentWithTag:(long long)tag;
- (BOOL)acceptsFirstResponder;
- (NSString *)accessibilityLabel;
- (id)accessibilityValue;
- (BOOL)accessibilityPerformPress;
- (signed char)isBordered;
- (void)setBordered:(signed char)bordered;
@end
