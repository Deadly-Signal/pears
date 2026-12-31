// SPDX-License-Identifier: MIT
#import <AppKit/NSScrubber.h>
#import <AppKit/NSEdgeInsets.h>

@interface NSScrubberRoundedSelectionBackgroundView : NSScrubberSelectionView {
@private
    NSColor *_tintColor;
}
@property (copy) NSColor *tintColor;
+ (NSSet *)keyPathsForValuesInvalidatingDisplay;
- (NSEdgeInsets)alignmentRectInsets;
- (BOOL)wantsUpdateLayer;
- (void)updateLayer;
@end
