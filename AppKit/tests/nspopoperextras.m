// SPDX-License-Identifier: MIT
#import <AppKit/NSPopoverColorWell.h>
#import <AppKit/NSPopoverAnimationController.h>
#import <AppKit/NSPopoverFrame.h>
#import <AppKit/NSLinearGradientView.h>
#import <AppKit/NSColor.h>
#import <assert.h>

int main(void)
{
    NSPopoverColorWell *well =
        [[NSPopoverColorWell alloc] initWithFrame:NSMakeRect(0, 0, 24, 24)];
    assert(well != nil);
    well.hasNoSelection = 1;
    assert(well.hasNoSelection);
    well.emptyColorEnabled = 0;
    assert(!well.isEmptyColorEnabled);

    NSPopoverAnimationController *controller =
        [[NSPopoverAnimationController alloc] init];
    controller.preferredEdge = 3;
    controller.positioningRect = NSMakeRect(2, 4, 8, 10);
    assert(controller.preferredEdge == 3);
    assert(NSEqualRects(controller.positioningRect, NSMakeRect(2, 4, 8, 10)));

    NSPopoverFrame *frame =
        [[NSPopoverFrame alloc] initWithFrame:NSMakeRect(0, 0, 40, 30)];
    frame.anchorEdge = 2;
    frame.anchorPoint = NSMakePoint(10, 12);
    assert(frame.anchorEdge == 2);
    assert(NSEqualPoints(frame.anchorPoint, NSMakePoint(10, 12)));

    NSLinearGradientView *gradientView =
        [[NSLinearGradientView alloc] initWithFrame:NSMakeRect(0, 0, 20, 20)];
    gradientView.normalizedGradientStartPoint = NSMakePoint(0, 0);
    gradientView.normalizedGradientEndPoint = NSMakePoint(1, 1);
    assert(NSEqualPoints(gradientView.normalizedGradientEndPoint,
                         NSMakePoint(1, 1)));
    return 0;
}
