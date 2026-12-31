// SPDX-License-Identifier: MIT
// Exercise stack configuration, arranged ordering, and frame layout.
#import <AppKit/NSStackView.h>
#include <math.h>

static BOOL nearly_equal(double a, double b)
{
    return fabs(a - b) < 0.01;
}

@interface RTLStackView : NSStackView
@end

@implementation RTLStackView
- (long long)userInterfaceLayoutDirection { return 1; }
@end

int main(void)
{
    NSStackView *stack = [[NSStackView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 240.0, 80.0)];
    if ([stack huggingPriorityForOrientation:
            NSUserInterfaceLayoutOrientationHorizontal] != 250.0f ||
        [stack clippingResistancePriorityForOrientation:
            NSUserInterfaceLayoutOrientationHorizontal] != 750.0f)
        return 45;
    NSView *first = [[NSView alloc] initWithFrame:NSZeroRect];
    NSView *second = [[NSView alloc] initWithFrame:NSZeroRect];
    NSView *third = [[NSView alloc] initWithFrame:NSZeroRect];

    stack.orientation = NSUserInterfaceLayoutOrientationVertical;
    stack.alignment = NSLayoutAttributeLeading;
    stack.distribution = NSStackViewDistributionEqualSpacing;
    stack.spacing = 7.5;
    stack.edgeInsets = (NSEdgeInsets){ 1.0, 2.0, 3.0, 4.0 };
    [stack addArrangedSubview:first];
    [stack addArrangedSubview:third];
    [stack insertArrangedSubview:second atIndex:1];

    NSArray<NSView *> *arranged = stack.arrangedSubviews;
    if (stack.orientation != NSUserInterfaceLayoutOrientationVertical ||
        stack.alignment != NSLayoutAttributeLeading ||
        stack.distribution != NSStackViewDistributionEqualSpacing ||
        stack.spacing != 7.5 || stack.edgeInsets.right != 4.0 ||
        arranged.count != 3 || arranged[0] != first ||
        arranged[1] != second || arranged[2] != third)
        return 1;

    [stack setHuggingPriority:251.0f
               forOrientation:NSUserInterfaceLayoutOrientationHorizontal];
    [stack setHuggingPriority:252.0f
               forOrientation:NSUserInterfaceLayoutOrientationVertical];
    [stack setClippingResistancePriority:751.0f
                          forOrientation:NSUserInterfaceLayoutOrientationHorizontal];
    [stack setClippingResistancePriority:752.0f
                          forOrientation:NSUserInterfaceLayoutOrientationVertical];
    [stack setHuggingPriority:1001.0f
               forOrientation:NSUserInterfaceLayoutOrientationHorizontal];
    [stack setClippingResistancePriority:NAN
                        forOrientation:NSUserInterfaceLayoutOrientationVertical];
    if ([stack huggingPriorityForOrientation:
            NSUserInterfaceLayoutOrientationHorizontal] != 251.0f ||
        [stack huggingPriorityForOrientation:
            NSUserInterfaceLayoutOrientationVertical] != 252.0f ||
        [stack clippingResistancePriorityForOrientation:
            NSUserInterfaceLayoutOrientationHorizontal] != 751.0f ||
        [stack clippingResistancePriorityForOrientation:
            NSUserInterfaceLayoutOrientationVertical] != 752.0f ||
        [stack huggingPriorityForOrientation:99] != 0.0f ||
        [stack clippingResistancePriorityForOrientation:99] != 0.0f)
        return 19;
    if ([stack visibilityPriorityForView:first] != 500.0f)
        return 25;
    [stack setVisibilityPriority:750.0f forView:first];
    if ([stack visibilityPriorityForView:first] != 750.0f)
        return 26;
    NSView *notArranged = [[NSView alloc] initWithFrame:NSZeroRect];
    if ([stack visibilityPriorityForView:notArranged] != 0.0f)
        return 27;
    [stack setVisibilityPriority:900.0f forView:notArranged];
    if ([stack visibilityPriorityForView:notArranged] != 0.0f)
        return 28;

    NSStackView *horizontal = [[NSStackView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 100.0, 40.0)];
    NSView *small = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 10, 10)];
    NSView *medium = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 20, 20)];
    NSView *large = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 30, 30)];
    horizontal.distribution = NSStackViewDistributionFillEqually;
    horizontal.alignment = NSLayoutAttributeCenterY;
    horizontal.edgeInsets = (NSEdgeInsets){ 4, 2, 6, 3 };
    horizontal.spacing = 5.0;
    [horizontal addArrangedSubview:small];
    [horizontal addArrangedSubview:medium];
    [horizontal addArrangedSubview:large];
    double equalWidth = (100.0 - 2.0 - 3.0 - 10.0) / 3.0;
    if (!nearly_equal(small.frame.size.width, equalWidth) ||
        !nearly_equal(medium.frame.size.width, equalWidth) ||
        !nearly_equal(large.frame.size.width, equalWidth) ||
        !nearly_equal(small.frame.origin.x, 2.0) ||
        !nearly_equal(medium.frame.origin.x, 2.0 + equalWidth + 5.0) ||
        !nearly_equal(large.frame.origin.x, 2.0 + 2.0 * (equalWidth + 5.0)))
        return 4;

    // Property mutations invalidate and recompute the affected geometry;
    // assigning the current value must leave that geometry unchanged.
    horizontal.spacing = 9.0;
    if (!nearly_equal(medium.frame.origin.x,
                      small.frame.origin.x + small.frame.size.width + 9.0))
        return 30;
    NSRect unchangedMediumFrame = medium.frame;
    horizontal.spacing = 9.0;
    if (!NSEqualRects(medium.frame, unchangedMediumFrame))
        return 31;
    horizontal.edgeInsets = (NSEdgeInsets){ 4, 12, 6, 3 };
    if (!nearly_equal(small.frame.origin.x, 12.0))
        return 32;
    horizontal.edgeInsets = (NSEdgeInsets){ 4, 2, 6, 3 };

    [horizontal setCustomSpacing:11.0 afterView:small];
    if ([horizontal customSpacingAfterView:small] != 11.0 ||
        [horizontal effectiveSpacingAfterView:small] != 11.0 ||
        !nearly_equal(medium.frame.origin.x, small.frame.origin.x +
                      small.frame.size.width + 11.0))
        return 23;
    [horizontal setCustomSpacing:-1.0 afterView:small];
    if ([horizontal customSpacingAfterView:small] != -1.0 ||
        [horizontal effectiveSpacingAfterView:small] != horizontal.spacing)
        return 24;

    horizontal.distribution = NSStackViewDistributionFillProportionally;
    if (!nearly_equal(small.frame.size.width / medium.frame.size.width, 0.5) ||
        !nearly_equal(medium.frame.size.width / large.frame.size.width, 2.0 / 3.0))
        return 5;

    horizontal.distribution = NSStackViewDistributionEqualCentering;
    double firstCenter = small.frame.origin.x + small.frame.size.width * 0.5;
    double lastCenter = large.frame.origin.x + large.frame.size.width * 0.5;
    double centerGap = (lastCenter - firstCenter) * 0.5;
    if (!nearly_equal(medium.frame.origin.x + medium.frame.size.width * 0.5 - firstCenter,
                      centerGap))
        return 6;
    horizontal.orientation = NSUserInterfaceLayoutOrientationVertical;
    if (!nearly_equal(small.frame.size.height, 10.0) ||
        nearly_equal(medium.frame.origin.y, small.frame.origin.y))
        return 33;
    horizontal.orientation = NSUserInterfaceLayoutOrientationHorizontal;

    NSStackView *vertical = [[NSStackView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 80.0, 100.0)];
    NSView *topView = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 10, 10)];
    NSView *middleView = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 15, 20)];
    NSView *bottomView = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 20, 30)];
    vertical.orientation = NSUserInterfaceLayoutOrientationVertical;
    vertical.alignment = NSLayoutAttributeLeading;
    vertical.distribution = NSStackViewDistributionEqualSpacing;
    vertical.edgeInsets = (NSEdgeInsets){ 10, 3, 10, 5 };
    vertical.spacing = 5.0;
    [vertical addArrangedSubview:topView];
    [vertical addArrangedSubview:middleView];
    [vertical addArrangedSubview:bottomView];
    if (!nearly_equal(topView.frame.origin.y, 80.0) ||
        !nearly_equal(middleView.frame.origin.y, 50.0) ||
        !nearly_equal(bottomView.frame.origin.y, 10.0) ||
        !nearly_equal(topView.frame.origin.x, 3.0))
        return 7;

    RTLStackView *rtlVertical = [[RTLStackView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 80.0, 40.0)];
    NSView *rtlLeading = [[NSView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 10.0, 10.0)];
    NSView *rtlTrailing = [[NSView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 10.0, 10.0)];
    rtlVertical.orientation = NSUserInterfaceLayoutOrientationVertical;
    rtlVertical.alignment = NSLayoutAttributeLeading;
    [rtlVertical addArrangedSubview:rtlLeading];
    if (!nearly_equal(rtlLeading.frame.origin.x, 70.0))
        return 39;
    rtlVertical.alignment = NSLayoutAttributeTrailing;
    [rtlVertical addArrangedSubview:rtlTrailing];
    if (!nearly_equal(rtlLeading.frame.origin.x, 0.0) ||
        !nearly_equal(rtlTrailing.frame.origin.x, 0.0))
        return 40;

    // EqualSpacing keeps explicit gaps as minima and distributes remaining
    // space equally instead of centering the whole content block.
    NSStackView *spacingStack = [[NSStackView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 100.0, 20.0)];
    NSView *spacingFirst = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 10, 10)];
    NSView *spacingSecond = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 20, 10)];
    NSView *spacingThird = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 10, 10)];
    spacingStack.distribution = NSStackViewDistributionEqualSpacing;
    spacingStack.spacing = 5.0;
    [spacingStack addArrangedSubview:spacingFirst];
    [spacingStack addArrangedSubview:spacingSecond];
    [spacingStack addArrangedSubview:spacingThird];
    if (!nearly_equal(spacingSecond.frame.origin.x -
                      NSMaxX(spacingFirst.frame), 30.0) ||
        !nearly_equal(spacingThird.frame.origin.x -
                      NSMaxX(spacingSecond.frame), 30.0) ||
        !nearly_equal(spacingFirst.frame.origin.x, 0.0))
        return 36;
    [spacingStack setCustomSpacing:40.0 afterView:spacingFirst];
    if (!nearly_equal(spacingSecond.frame.origin.x -
                      NSMaxX(spacingFirst.frame), 40.0) ||
        !nearly_equal(spacingThird.frame.origin.x -
                      NSMaxX(spacingSecond.frame), 20.0))
        return 37;

    NSRect hiddenFrame = middleView.frame;
    vertical.detachesHiddenViews = YES;
    middleView.hidden = YES;
    if (!nearly_equal(topView.frame.origin.y, 80.0) ||
        !nearly_equal(bottomView.frame.origin.y, 10.0) ||
        !NSEqualRects(middleView.frame, hiddenFrame) ||
        middleView.superview != nil ||
        ![vertical.detachedViews isEqual:@[middleView]] ||
        vertical.arrangedSubviews.count != 3)
        return 8;
    // If another hierarchy operation reattaches a hidden view first, the
    // stack must still clear its detached bookkeeping when the view unhides.
    [vertical addSubview:middleView];
    middleView.hidden = NO;
    if (middleView.superview != vertical || vertical.detachedViews.count != 0 ||
        vertical.arrangedSubviews.count != 3 || vertical.subviews.count != 3)
        return 15;
    middleView.hidden = YES;
    vertical.detachesHiddenViews = NO;
    if (middleView.superview != vertical || vertical.detachedViews.count != 0)
        return 16;
    vertical.detachesHiddenViews = YES;
    if (middleView.superview != nil ||
        ![vertical.detachedViews isEqual:@[middleView]])
        return 17;
    if ([[vertical viewsInGravity:NSStackViewGravityCenter]
            containsObject:middleView])
        return 41;
    [vertical removeView:middleView];
    if (vertical.detachedViews.count != 0 || vertical.arrangedSubviews.count != 2 ||
        [[vertical viewsInGravity:NSStackViewGravityCenter]
            containsObject:middleView])
        return 18;

    // A detached arranged view keeps its natural dimensions remapped to the
    // new stacking axis, rather than retaining stale horizontal geometry.
    NSStackView *detachedGeometry = [[NSStackView alloc]
        initWithFrame:NSMakeRect(0, 0, 80, 40)];
    NSView *detached = [[NSView alloc] initWithFrame:NSMakeRect(3, 4, 12, 7)];
    [detachedGeometry addArrangedSubview:detached];
    detachedGeometry.detachesHiddenViews = YES;
    detached.hidden = YES;
    detachedGeometry.orientation = NSUserInterfaceLayoutOrientationVertical;
    if (!nearly_equal(detached.frame.size.width, 7.0) ||
        !nearly_equal(detached.frame.size.height, 12.0) ||
        detached.superview != nil)
        return 34;
    detachedGeometry.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    if (!nearly_equal(detached.frame.size.width, 12.0) ||
        !nearly_equal(detached.frame.size.height, 7.0))
        return 35;

    [horizontal setFrameSize:NSMakeSize(130.0, 40.0)];
    equalWidth = (130.0 - 2.0 - 3.0 - 10.0) / 3.0;
    horizontal.distribution = NSStackViewDistributionFillEqually;
    if (!nearly_equal(small.frame.size.width, equalWidth))
        return 9;

    // Fill compression must honor the available size even when one member
    // would hit zero under an equal absolute reduction.
    NSStackView *compressed = [[NSStackView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 45.0, 20.0)];
    NSView *wide = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 90, 10)];
    NSView *narrow = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 10, 10)];
    compressed.distribution = NSStackViewDistributionFill;
    compressed.spacing = 5.0;
    [compressed addArrangedSubview:wide];
    [compressed addArrangedSubview:narrow];
    if (!nearly_equal(wide.frame.size.width, 36.0) ||
        !nearly_equal(narrow.frame.size.width, 4.0) ||
        !nearly_equal(NSMaxX(narrow.frame), 45.0))
        return 43;

    NSStackView *priorityStack = [[NSStackView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 20.0, 10.0)];
    NSView *lowPriority = [[NSView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 20.0, 10.0)];
    NSView *highPriority = [[NSView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 20.0, 10.0)];
    priorityStack.distribution = NSStackViewDistributionFill;
    [priorityStack addArrangedSubview:lowPriority];
    [priorityStack addArrangedSubview:highPriority];
    [priorityStack setVisibilityPriority:100.0f forView:lowPriority];
    [priorityStack setVisibilityPriority:900.0f forView:highPriority];
    if (!nearly_equal(lowPriority.frame.size.width, 0.0) ||
        !nearly_equal(highPriority.frame.size.width, 20.0))
        return 44;

    [stack removeArrangedSubview:second];
    if (stack.arrangedSubviews.count != 2 || second.superview != stack)
        return 10;
    [stack setVisibilityPriority:800.0f forView:second];
    if ([stack visibilityPriorityForView:second] != 0.0f)
        return 29;
    [stack removeView:second];
    if (second.superview != nil || stack.subviews.count != 2)
        return 11;

    NSStackView *gravityStack = [[NSStackView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 120.0, 30.0)];
    NSView *leading = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 10, 10)];
    NSView *center = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 10, 10)];
    NSView *centerInserted = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 10, 10)];
    NSView *trailing = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 10, 10)];
    [gravityStack addView:leading inGravity:NSStackViewGravityLeading];
    [gravityStack addArrangedSubview:center];
    [gravityStack addView:trailing inGravity:NSStackViewGravityTrailing];
    [gravityStack insertView:centerInserted atIndex:0
                   inGravity:NSStackViewGravityCenter];
    if (![[gravityStack viewsInGravity:NSStackViewGravityLeading]
            isEqual:@[leading]] ||
        ![[gravityStack viewsInGravity:NSStackViewGravityCenter]
            isEqual:@[centerInserted, center]] ||
        ![[gravityStack viewsInGravity:NSStackViewGravityTrailing]
            isEqual:@[trailing]] ||
        ![gravityStack.arrangedSubviews
            isEqual:@[leading, centerInserted, center, trailing]])
        return 12;

    NSView *replacementLeading = [[NSView alloc]
        initWithFrame:NSMakeRect(0, 0, 12, 10)];
    [gravityStack setViews:@[replacementLeading] inGravity:NSStackViewGravityLeading];
    if (leading.superview != nil || replacementLeading.superview != gravityStack ||
        ![[gravityStack viewsInGravity:NSStackViewGravityLeading]
            isEqual:@[replacementLeading]] ||
        ![gravityStack.arrangedSubviews
            isEqual:@[replacementLeading, centerInserted, center, trailing]])
        return 13;
    if ([[gravityStack viewsInGravity:0] count] != 0)
        return 14;
    if ([[gravityStack viewsInGravity:NSStackViewGravityLeading]
            containsObject:leading] || leading.superview != nil)
        return 42;

    NSRect replacementFrame = replacementLeading.frame;
    [gravityStack setViews:@[replacementLeading] inGravity:NSStackViewGravityLeading];
    if (replacementLeading.superview != gravityStack ||
        gravityStack.subviews.count != 4 ||
        !NSEqualRects(replacementLeading.frame, replacementFrame) ||
        ![[gravityStack viewsInGravity:NSStackViewGravityLeading]
            isEqual:@[replacementLeading]])
        return 38;

    // Moving an existing arranged view to another gravity must update both
    // the gravity buckets and the flattened arranged order without duplicating
    // the hierarchy attachment.
    [gravityStack insertView:centerInserted atIndex:0
                   inGravity:NSStackViewGravityTrailing];
    if (![gravityStack.arrangedSubviews
            isEqual:@[replacementLeading, center, trailing, centerInserted]] ||
        ![[gravityStack viewsInGravity:NSStackViewGravityCenter]
            isEqual:@[center]] ||
        ![[gravityStack viewsInGravity:NSStackViewGravityTrailing]
            isEqual:@[centerInserted, trailing]] ||
        centerInserted.superview != gravityStack ||
        gravityStack.subviews.count != 4)
        return 20;

    // Removing arranged membership is distinct from removing the actual view.
    [gravityStack removeArrangedSubview:center];
    if (center.superview != gravityStack ||
        [gravityStack.arrangedSubviews containsObject:center] ||
        gravityStack.subviews.count != 4)
        return 21;
    [center removeFromSuperview];
    if (center.superview != nil || gravityStack.subviews.count != 3 ||
        [gravityStack.arrangedSubviews containsObject:center])
        return 22;
    return 0;
}
