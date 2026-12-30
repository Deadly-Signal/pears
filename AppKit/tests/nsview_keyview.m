// SPDX-License-Identifier: MIT
// Check weak out-of-line NSView key-view link ownership and replacement.
#import <AppKit/NSView.h>

int main(void)
{
    NSView *first = [[NSView alloc] initWithFrame:NSMakeRect(0.0, 0.0, 20.0, 20.0)];
    NSView *second = [[NSView alloc] initWithFrame:NSMakeRect(0.0, 0.0, 20.0, 20.0)];
    NSView *third = [[NSView alloc] initWithFrame:NSMakeRect(0.0, 0.0, 20.0, 20.0)];

    [first setNextKeyView:second];
    if (first.nextKeyView != second || second.previousKeyView != first)
        return 1;

    [first setNextKeyView:third];
    if (first.nextKeyView != third || third.previousKeyView != first ||
        second.previousKeyView != nil)
        return 2;

    [second setNextKeyView:third];
    if (second.nextKeyView != third || third.previousKeyView != second ||
        first.nextKeyView != nil)
        return 3;

    [second setNextKeyView:nil];
    if (second.nextKeyView != nil || third.previousKeyView != nil)
        return 4;

    [third setNextKeyView:third];
    if (third.nextKeyView != nil)
        return 5;
    return 0;
}
