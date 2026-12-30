// SPDX-License-Identifier: MIT
// Exercise stack configuration and arranged-view ordering without layout.
#import <AppKit/NSStackView.h>

int main(void)
{
    NSStackView *stack = [[NSStackView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 240.0, 80.0)];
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

    [stack removeArrangedSubview:second];
    if (stack.arrangedSubviews.count != 2 || second.superview != stack)
        return 2;
    [stack removeView:second];
    return second.superview == nil && stack.subviews.count == 2 ? 0 : 3;
}
