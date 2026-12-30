// SPDX-License-Identifier: MIT
// Check deterministic pane geometry and arranged-subview bookkeeping.
#import <AppKit/NSSplitView.h>
#include <math.h>

@interface DividerConstraintProbe : NSObject <NSSplitViewDelegate>
@property double minimum;
@property double maximum;
@property unsigned int calls;
@property NSRect effectiveRect;
@property unsigned int willResizeCalls;
@property unsigned int didResizeCalls;
@end

@implementation DividerConstraintProbe
- (void)splitViewWillResizeSubviews:(NSSplitView *)splitView
{
    (void)splitView;
    self.willResizeCalls++;
}
- (void)splitViewDidResizeSubviews:(NSSplitView *)splitView
{
    (void)splitView;
    self.didResizeCalls++;
}
- (double)splitView:(NSSplitView *)splitView
    constrainMinCoordinate:(double)proposed ofSubviewAt:(long long)index
{
    (void)splitView;
    self.calls++;
    return index == 0 ? fmax(proposed, self.minimum) : proposed;
}
- (NSRect)splitView:(NSSplitView *)splitView effectiveRect:(NSRect)rect
    forDrawnRect:(NSRect)drawnRect ofDividerAtIndex:(long long)index
{
    (void)splitView;
    (void)drawnRect;
    self.calls++;
    return index == 0 ? self.effectiveRect : rect;
}
- (double)splitView:(NSSplitView *)splitView
    constrainMaxCoordinate:(double)proposed ofSubviewAt:(long long)index
{
    (void)splitView;
    self.calls++;
    return index == 0 ? fmin(proposed, self.maximum) : proposed;
}
- (double)splitView:(NSSplitView *)splitView
    constrainSplitPosition:(double)position ofSubviewAt:(long long)index
{
    (void)splitView;
    self.calls++;
    return index == 0 ? floor(position / 25.0) * 25.0 : position;
}
@end

int main(void)
{
    NSSplitView *splitView = [[NSSplitView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 310.0, 100.0)];
    NSView *leading = [[NSView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 40.0, 100.0)];
    NSView *trailing = [[NSView alloc]
        initWithFrame:NSMakeRect(40.0, 0.0, 40.0, 100.0)];
    [splitView addArrangedSubview:leading];
    [splitView addArrangedSubview:trailing];
    if (splitView.arrangedSubviews.count != 2 ||
        splitView.dividerStyle != NSSplitViewDividerStyleThick ||
        splitView.dividerThickness != 10.0 ||
        leading.frame.size.width + trailing.frame.size.width != 300.0 ||
        trailing.frame.origin.x != leading.frame.size.width + 10.0)
        return 1;
    if ([splitView isSubviewCollapsed:leading] ||
        [splitView isSubviewCollapsed:[[NSView alloc] initWithFrame:NSZeroRect]])
        return 19;
    leading.hidden = YES;
    if (![splitView isSubviewCollapsed:leading])
        return 20;
    leading.hidden = NO;
    if ([splitView isSubviewCollapsed:leading])
        return 21;
    if ([splitView holdingPriorityForSubviewAtIndex:0] != 250.0f)
        return 11;
    [splitView setHoldingPriority:375.0f forSubviewAtIndex:0];
    if ([splitView holdingPriorityForSubviewAtIndex:0] != 375.0f ||
        [splitView holdingPriorityForSubviewAtIndex:1] != 250.0f)
        return 12;
    [splitView setHoldingPriority:1000.0f forSubviewAtIndex:0];
    double oldLeadingWidth = leading.frame.size.width;
    double oldTrailingWidth = trailing.frame.size.width;
    [splitView setFrameSize:NSMakeSize(410.0, 100.0)];
    if (fabs((leading.frame.size.width - oldLeadingWidth) - 20.0) > 1e-6 ||
        fabs((trailing.frame.size.width - oldTrailingWidth) - 80.0) > 1e-6)
        return 15;
    [splitView setFrameSize:NSMakeSize(310.0, 100.0)];
    [splitView setHoldingPriority:0.0f forSubviewAtIndex:0];
    [splitView setHoldingPriority:NAN forSubviewAtIndex:0];
    if ([splitView holdingPriorityForSubviewAtIndex:0] != 1000.0f)
        return 14;
    [splitView setHoldingPriority:500.0f forSubviewAtIndex:9];
    if ([splitView holdingPriorityForSubviewAtIndex:9] != 250.0f)
        return 13;
    if ([splitView hitTest:NSMakePoint(155.0, 50.0)] != splitView ||
        [splitView hitTest:NSMakePoint(10.0, 50.0)] != leading)
        return 9;
    NSRect verticalDivider = [splitView dividerRectAtIndex:0];
    if (verticalDivider.origin.x != 150.0 ||
        verticalDivider.size.width != 10.0 ||
        verticalDivider.size.height != 100.0 ||
        !NSEqualRects([splitView dividerRectAtIndex:5], NSZeroRect))
        return 16;
    if ([splitView hitTest:NSMakePoint(155.0, 100.0)] != nil)
        return 10;

    [splitView setPosition:190.0 ofDividerAtIndex:0];
    if ([splitView positionOfDividerAtIndex:0] != 190.0 ||
        leading.frame.size.width != 190.0 ||
        trailing.frame.origin.x != 200.0 ||
        trailing.frame.size.width != 110.0)
        return 2;

    DividerConstraintProbe *constraintDelegate =
        [[DividerConstraintProbe alloc] init];
    constraintDelegate.minimum = 80.0;
    constraintDelegate.maximum = 220.0;
    constraintDelegate.effectiveRect = NSMakeRect(230.0, 20.0, 30.0, 60.0);
    splitView.delegate = constraintDelegate;
    if ([splitView minPossiblePositionOfDividerAtIndex:0] != 80.0 ||
        [splitView maxPossiblePositionOfDividerAtIndex:0] != 220.0)
        return 5;
    if ([splitView hitTest:NSMakePoint(240.0, 40.0)] != splitView ||
        [splitView hitTest:NSMakePoint(229.0, 40.0)] == splitView)
        return 17;
    [splitView setPosition:65.0 ofDividerAtIndex:0];
    if ([splitView positionOfDividerAtIndex:0] != 80.0)
        return 6;
    [splitView setPosition:300.0 ofDividerAtIndex:0];
    if ([splitView positionOfDividerAtIndex:0] != 220.0)
        return 7;
    [splitView setPosition:193.0 ofDividerAtIndex:0];
    if ([splitView positionOfDividerAtIndex:0] != 175.0 ||
        constraintDelegate.calls < 9 ||
        constraintDelegate.willResizeCalls != 3 ||
        constraintDelegate.didResizeCalls != 3)
        return 8;
    [splitView setPosition:175.0 ofDividerAtIndex:0];
    if (constraintDelegate.willResizeCalls != 3 ||
        constraintDelegate.didResizeCalls != 3)
        return 22;
    splitView.delegate = nil;
    [splitView setPosition:190.0 ofDividerAtIndex:0];
    splitView.vertical = NO;
    splitView.dividerStyle = NSSplitViewDividerStyleThin;
    if (splitView.isVertical || splitView.dividerThickness != 1.0 ||
        leading.frame.size.height != 49.5 ||
        trailing.frame.origin.y != 50.5)
        return 3;
    NSRect horizontalDivider = [splitView dividerRectAtIndex:0];
    if (horizontalDivider.origin.y != 49.5 ||
        horizontalDivider.size.height != 1.0 ||
        horizontalDivider.size.width != 310.0)
        return 18;

    [splitView removeArrangedSubview:leading];
    return splitView.arrangedSubviews.count == 1 &&
        splitView.subviews.count == 2 ? 0 : 4;
}
