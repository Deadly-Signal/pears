// SPDX-License-Identifier: MIT
#import <AppKit/NSSurface.h>
#import <AppKit/NSFunctionRow.h>
#import <AppKit/NSScrubberOutlineSelectionOverlayView.h>
#import <AppKit/NSScrubberRoundedSelectionBackgroundView.h>
#import <assert.h>

int main(void)
{
    NSSurface *surface = [[NSSurface alloc] initWithFrame:NSMakeRect(2, 3, 40, 20) inWindow:nil];
    assert(NSEqualRects(surface.frame, NSMakeRect(2, 3, 40, 20)));
    surface.alphaValue = 2.0;
    assert(surface.alphaValue == 1.0);
    surface.alphaValue = -1.0;
    assert(surface.alphaValue == 0.0);

    NSFunctionRow *first = [NSFunctionRow new];
    NSFunctionRow *second = [NSFunctionRow new];
    [NSFunctionRow addActiveFunctionRow:first];
    [NSFunctionRow addActiveFunctionRow:first];
    [NSFunctionRow addActiveFunctionRow:second];
    assert([NSFunctionRow activeFunctionRows].count == 2);
    [NSFunctionRow removeActiveFunctionRow:first];
    assert([NSFunctionRow activeFunctionRows].count == 1);

    NSScrubberOutlineSelectionOverlayView *outline =
        [[NSScrubberOutlineSelectionOverlayView alloc] initWithFrame:NSMakeRect(0, 0, 10, 10)];
    outline.showsHighlight = YES;
    assert(outline.showsHighlight);
    NSScrubberRoundedSelectionBackgroundView *rounded =
        [[NSScrubberRoundedSelectionBackgroundView alloc] initWithFrame:NSZeroRect];
    assert(rounded.tintColor == nil);
    return 0;
}
