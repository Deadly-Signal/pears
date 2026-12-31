// SPDX-License-Identifier: MIT
// Target fixture for point/rectangle conversion and frontmost view picking.
#import <AppKit/NSView.h>

@interface TopDownView : NSView
@end
@implementation TopDownView
- (BOOL)isFlipped { return YES; }
@end

int main(void)
{
    NSView *root = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 200, 100)];
    NSView *child = [[NSView alloc] initWithFrame:NSMakeRect(10, 20, 40, 30)];
    TopDownView *flipped = [[TopDownView alloc] initWithFrame:NSMakeRect(100, 20, 40, 30)];
    [root addSubview:child];
    [root addSubview:flipped];

    NSPoint point = [child convertPoint:NSMakePoint(5, 6) toView:root];
    if (point.x != 15 || point.y != 26)
        return 1;
    point = [flipped convertPoint:NSMakePoint(5, 6) toView:root];
    if (point.x != 105 || point.y != 44)
        return 2;
    point = [root convertPoint:point fromView:flipped];
    if (point.x != 5 || point.y != 6)
        return 3;

    NSRect rect = [flipped convertRect:NSMakeRect(2, 3, 4, 5) toView:root];
    if (rect.origin.x != 102 || rect.origin.y != 42 ||
        rect.size.width != 4 || rect.size.height != 5)
        return 4;
    if ([root hitTest:NSMakePoint(105, 44)] != flipped)
        return 5;
    if ([root hitTest:NSMakePoint(15, 26)] != child)
        return 6;
    if ([root hitTest:NSMakePoint(190, 90)] != root)
        return 7;
    child.alphaValue = 0.0;
    if ([root hitTest:NSMakePoint(15, 26)] == child)
        return 7;
    child.alphaValue = 1.0;

    NSView *middle = [[NSView alloc] initWithFrame:NSMakeRect(20, 10, 80, 60)];
    NSView *deep = [[NSView alloc] initWithFrame:NSMakeRect(5, 6, 40, 30)];
    [root addSubview:middle];
    [middle addSubview:deep];
    [middle setBounds:NSMakeRect(2, 3, 40, 30)];
    [deep setBounds:NSMakeRect(4, 5, 20, 15)];
    point = [deep convertPoint:NSMakePoint(8, 8) toView:root];
    NSPoint back = [root convertPoint:point fromView:deep];
    if (back.x != 8 || back.y != 8)
        return 8;
    NSSize convertedSize = [deep convertSize:NSMakeSize(10, 5) toView:root];
    if (convertedSize.width != 40 || convertedSize.height != 20)
        return 9;
    convertedSize = [root convertSize:NSMakeSize(10, 5) fromView:deep];
    if (convertedSize.width != 40 || convertedSize.height != 20)
        return 9;
    NSRect visible = deep.visibleRect;
    if (visible.size.width <= 0 || visible.size.height <= 0)
        return 10;
    NSView *overflowParent = [[NSView alloc]
        initWithFrame:NSMakeRect(0, 0, 20, 20)];
    NSView *overflowChild = [[NSView alloc]
        initWithFrame:NSMakeRect(15, 15, 20, 20)];
    [overflowParent addSubview:overflowChild];
    if (overflowChild.visibleRect.size.width != 20 ||
        overflowChild.visibleRect.size.height != 20)
        return 14;
    overflowParent.clipsToBounds = YES;
    if (overflowChild.visibleRect.size.width != 5 ||
        overflowChild.visibleRect.size.height != 5)
        return 15;
    NSRect scan = [deep centerScanRect:NSMakeRect(0.7, 0.7, 2, 2)];
    if (scan.origin.x != 1 || scan.origin.y != 1)
        return 11;
    NSView *otherRoot = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 30, 30)];
    NSPoint unchanged = [deep convertPoint:NSMakePoint(3, 4) toView:otherRoot];
    if (unchanged.x != 3 || unchanged.y != 4)
        return 12;
    [middle setHidden:YES];
    if (!NSEqualRects(deep.visibleRect, NSZeroRect))
        return 13;
    return 0;
}
