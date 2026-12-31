// SPDX-License-Identifier: MIT
#import <AppKit/NSScrubber.h>
#import <AppKit/NSEdgeInsets.h>

@interface NSScrubberOutlineSelectionOverlayView : NSScrubberSelectionView {
@private
    unsigned int _previousDrawSelected:1;
    unsigned int _previousDrawHighlight:1;
    unsigned int _allowsHighlight:1;
    unsigned int _reservedOverlayFlags:29;
}
@property BOOL showsHighlight;
- (NSEdgeInsets)alignmentRectInsets;
- (CGFloat)itemCornerRadius;
- (BOOL)wantsUpdateLayer;
- (void)updateLayer;
@end
