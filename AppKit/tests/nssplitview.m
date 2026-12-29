// SPDX-License-Identifier: MIT
// Check deterministic pane geometry and arranged-subview bookkeeping.
#import <AppKit/NSSplitView.h>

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
        leading.frame.size.width != 150.0 ||
        trailing.frame.origin.x != 160.0)
        return 1;

    [splitView setPosition:190.0 ofDividerAtIndex:0];
    if ([splitView positionOfDividerAtIndex:0] != 190.0 ||
        leading.frame.size.width != 190.0 ||
        trailing.frame.origin.x != 200.0 ||
        trailing.frame.size.width != 110.0)
        return 2;
    splitView.vertical = NO;
    splitView.dividerStyle = NSSplitViewDividerStyleThin;
    if (splitView.isVertical || splitView.dividerThickness != 1.0 ||
        leading.frame.size.height != 49.5 ||
        trailing.frame.origin.y != 50.5)
        return 3;

    [splitView removeArrangedSubview:leading];
    return splitView.arrangedSubviews.count == 1 &&
        splitView.subviews.count == 2 ? 0 : 4;
}
