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
    return 0;
}
