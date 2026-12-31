// SPDX-License-Identifier: MIT
// Checks layout geometry updates and item state transitions.
#import <AppKit/NSStatusBar.h>
#import <AppKit/NSStatusItem.h>
#import <AppKit/NSStatusBarButton.h>
#import <AppKit/NSView.h>
#import <math.h>

int main(void)
{
    NSStatusBar *bar = [[NSStatusBar alloc] init];
    if (bar == nil || bar.isVertical || !isfinite(bar.thickness) ||
        bar.thickness <= 0.0)
        return 1;

    NSStatusItem *first = [bar statusItemWithLength:30.0];
    NSStatusItem *second = [bar statusItemWithLength:42.0];
    if (first == nil || second == nil || bar.numberOfStatusItems != 2)
        return 2;
    if (fabs(NSWidth(first.button.frame) - 30.0) > 0.01 ||
        fabs(NSWidth(second.button.frame) - 42.0) > 0.01)
        return 3;

    second.length = -2.0;
    if (fabs(NSWidth(second.button.frame) - bar.thickness) > 0.01)
        return 4;
    second.length = 3000.0;
    if (second.length != 3000.0 ||
        NSWidth(second.button.frame) <= 0.0 ||
        NSWidth(second.button.frame) > 2048.0)
        return 12;
    second.length = 42.0;
    double firstOrigin = NSMinX(first.button.frame);
    second.visible = NO;
    if (!second.button.hidden ||
        NSMinX(first.button.frame) <= firstOrigin)
        return 5;
    second.visible = YES;
    second.enabled = NO;
    if (!second.button.hidden || !second.button.appearsDisabled)
        return 6;

    second.enabled = YES;
    second.highlightMode = YES;
    if (second.button.hidden || second.button.state != 1)
        return 7;

    NSView *custom = [[NSView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 53.0, 17.0)];
    second.view = custom;
    NSStatusBarButton *nativeButton = second.button;
    if (second.view != custom || nativeButton == nil ||
        nativeButton.superview != nil || custom.superview == nil)
        return 8;
    second.view = nil;
    if (second.view != nil || second.button != nativeButton ||
        nativeButton.superview == nil)
        return 9;

    second.autosaveName = @"test.status.item";
    if (![second.autosaveName isEqualToString:@"test.status.item"])
        return 10;
    [bar removeStatusItem:first];
    [bar removeStatusItem:second];
    if (bar.numberOfStatusItems != 0 || first.statusBar != nil ||
        second.statusBar != nil)
        return 11;
    return 0;
}
