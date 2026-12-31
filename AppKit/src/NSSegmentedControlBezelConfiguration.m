// SPDX-License-Identifier: MIT
#import <AppKit/NSSegmentedControlBezelConfiguration.h>

@implementation NSSegmentedControlBezelConfiguration
@synthesize appearance, selectedSegmentBezelColor, compressibleOptions, font;
@synthesize segmentStyle, segmentDistribution, layoutDirection, controlSize;
@synthesize presentationState, highlightedSegment;
@synthesize drawsBezel, isEnabled, isHighlighted, inToolbar, inTouchBar;
@synthesize useSlidingStyle, useTextStyle, allowsRollover, hasAnyRollover;
@synthesize wantsGroupRollover, animateChanges;

- (long long)borderShape { return _borderShape; }
- (void)setBorderShape:(long long)value { _borderShape = value; }
- (instancetype)init
{
    self = [super init];
    if (self != nil)
        isEnabled = 1;
    return self;
}
- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    NSSegmentedControlBezelConfiguration *copy = [[[self class] alloc] init];
    copy.drawsBezel = drawsBezel;
    copy.isEnabled = isEnabled;
    copy.isHighlighted = isHighlighted;
    copy.inToolbar = inToolbar;
    copy.inTouchBar = inTouchBar;
    copy.useSlidingStyle = useSlidingStyle;
    copy.useTextStyle = useTextStyle;
    copy.allowsRollover = allowsRollover;
    copy.hasAnyRollover = hasAnyRollover;
    copy.wantsGroupRollover = wantsGroupRollover;
    copy.animateChanges = animateChanges;
    copy.appearance = appearance;
    copy.selectedSegmentBezelColor = selectedSegmentBezelColor;
    copy.compressibleOptions = compressibleOptions;
    copy.font = font;
    copy.segmentStyle = segmentStyle;
    copy.segmentDistribution = segmentDistribution;
    copy.layoutDirection = layoutDirection;
    copy.controlSize = controlSize;
    copy.presentationState = presentationState;
    copy.highlightedSegment = highlightedSegment;
    copy.borderShape = _borderShape;
    return copy;
}
@end
