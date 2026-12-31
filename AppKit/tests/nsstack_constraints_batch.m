// SPDX-License-Identifier: MIT
// TODO: Replace frame fallback assertions with native constraint-engine checks
// once NSLayoutConstraint construction/activation is implemented.
#import <AppKit/NSStackView.h>
#import <AppKit/NSGridView.h>
#include <assert.h>
#include <math.h>

@interface PearsBaselineFixture : NSView
@end

@implementation PearsBaselineFixture
- (double)firstBaselineOffsetFromTop { return 7.0; }
- (double)lastBaselineOffsetFromBottom { return 3.0; }
@end

int main(void)
{
    NSStackView *stack = [[NSStackView alloc]
        initWithFrame:NSMakeRect(0, 0, 120, 40)];
    PearsBaselineFixture *view = [[PearsBaselineFixture alloc]
        initWithFrame:NSMakeRect(10, 8, 30, 20)];
    [stack addArrangedSubview:view];
    assert(fabs(stack.firstBaselineOffsetFromTop - 15.0) < 0.01);
    assert(fabs(stack.lastBaselineOffsetFromBottom - 15.0) < 0.01);
    stack.baselineRelativeArrangement = YES;
    stack.spacing = 6.0;
    [stack updateConstraints];
    assert(view.superview == stack);
    // This call is also the compatibility check for runtimes that expose
    // NSLayoutConstraint dynamically rather than through public headers.
    [stack updateConstraints];

    NSGridView *grid = [NSGridView gridViewWithViews:@[
        @[[[NSView alloc] initWithFrame:NSMakeRect(0, 0, 20, 10)],
          [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 15, 10)]],
        @[[[NSView alloc] initWithFrame:NSMakeRect(0, 0, 10, 12)],
          [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 10, 8)]]
    ]];
    [grid setFrameSize:NSMakeSize(100, 80)];
    [grid columnAtIndex:0].width = 20;
    [grid columnAtIndex:1].width = 30;
    [grid rowAtIndex:0].height = 10;
    [grid rowAtIndex:1].height = 12;
    NSView *spanning = [grid cellAtColumnIndex:0 rowIndex:0].contentView;
    [grid mergeCellsInHorizontalRange:NSMakeRange(0, 2)
                         verticalRange:NSMakeRange(0, 2)];
    assert(fabs(spanning.frame.size.width - 50.0) < 0.01);
    assert(fabs(spanning.frame.size.height - 22.0) < 0.01);
    [grid columnAtIndex:1].width = 40;
    assert(fabs(spanning.frame.size.width - 60.0) < 0.01);
    return 0;
}
