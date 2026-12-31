// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
#import <AppKit/NSTouchBar.h>
@interface NSTouchBarItemContainerView : NSView {
@private
    NSTouchBarItem *_touchBarItem;
    NSView *_itemView;
    NSSize _minSize, _maxSize, _preferredSize, _reducedMetricsThreshold;
    signed char _isSpace, _isInCustomizationPalette, _isEncapsulatingLayoutEngine, _isMeasuringView, _forcesReducedMetricsCompression;
    long long _priorityIndex;
    id _layoutDelegate;
}
@property (retain) NSTouchBarItem *touchBarItem;
@property signed char isInCustomizationPalette;
@property long long priorityIndex;
@property (retain) id compressionItemContainingItem;
@property (retain) id layoutDelegate;
@property signed char forcesReducedMetricsCompression;
@property (readonly) NSSize minSize;
@property (readonly) NSSize maxSize;
@property (readonly) signed char isSpace;
@property (readonly) NSSize preferredSize;
@property (readonly) NSSize contentClippingSize;
@property (readonly) NSSize compressedMinSize;
@property (readonly) unsigned long long itemPosition;
@property (readonly) double preferredZOrder;
@property (readonly) double preferredTrailingPosition;
@property (readonly) signed char participatesInOverflow;
@property (readonly) signed char isTitle;
- (void)layout;
- (NSSize)sizeThatFitsProposedLayoutSize:(NSSize)size;
@end
