// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <AppKit/NSColor.h>

@interface NSScrubberArrangedView : NSView {
@private
    os_unfair_lock _flagLock;
    unsigned int _selected : 1;
    unsigned int _highlighted : 1;
    unsigned int _reservedFlags : 30;
}
- (BOOL)isSelected;
- (void)setSelected:(BOOL)value;
- (BOOL)isHighlighted;
- (void)setHighlighted:(BOOL)value;
- (void)applyLayoutAttributes:(id)attributes;
@end

@interface NSScrubberItemView : NSScrubberArrangedView {
@private
    id _background;
    id _foreground;
    id _maskOne;
    id _maskTwo;
    unsigned int _edge : 2;
    unsigned int _reservedEdge : 30;
}
- (void)prepareForReuse;
- (void)applyLayoutAttributes:(id)attributes;
@end

@interface NSColorSwatchScrubberItemView : NSScrubberItemView {
@private
    id _colorView;
    id _roundedRectView;
    signed char _isLeftmostItem;
    signed char _isRightmostItem;
    signed char _forceOutline;
}
@property (nonatomic, copy) NSColor *color;
@property (nonatomic) BOOL isLeftmostItem;
@property (nonatomic) BOOL isRightmostItem;
@property (nonatomic) BOOL forceOutline;
- (void)prepareForReuse;
- (void)applyLayoutAttributes:(id)attributes;
@end
