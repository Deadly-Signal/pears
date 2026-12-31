// SPDX-License-Identifier: MIT
#import <AppKit/NSCoordinateSpace.h>
#import <AppKit/NSFloatRange.h>
#import <AppKit/NSHitTestContext.h>
#import <AppKit/NSPressureConfiguration.h>
#import <AppKit/NSRectSet.h>
#import <AppKit/NSSelectionArray.h>

int main(void)
{
    NSCoordinateSpace *space = [NSCoordinateSpace coordinateSpaceWithBackingScaleFactor:2.0 bounds:NSMakeRect(0,0,100,100) flipped:YES];
    if (space.backingScaleFactor != 2.0 || !space.isFlipped ||
        !NSEqualRects([space convertRectToBacking:NSMakeRect(1,2,3,4)],NSMakeRect(2,4,6,8))) return 1;
    NSFloatRange *range=[NSFloatRange rangeWithLocation:2.0 length:5.0];
    if (![[range intersectionWithRange:[NSFloatRange rangeWithLocation:4.0 length:4.0]] isEqualToRange:[NSFloatRange rangeWithLocation:4.0 length:3.0]]) return 2;
    NSHitTestContext *context=[NSHitTestContext contextWithPoint:NSMakePoint(4,4) radius:2];
    if (![context containsPoint:NSMakePoint(5,4)] || [context containsPoint:NSMakePoint(7,4)]) return 3;
    NSRectSet *set=[NSRectSet new]; [set addRect:NSMakeRect(0,0,10,10)];
    if (![set containsPoint:NSMakePoint(5,5)] || ![set intersectsRect:NSMakeRect(9,9,2,2)]) return 4;
    NSSelectionArray *selection=[NSSelectionArray arrayWithRange:NSMakeRange(3,3)];
    if (selection.count!=3 || !NSEqualRanges([selection rangeAtIndex:0],NSMakeRange(3,3))) return 5;
    NSPressureConfiguration *pressure=[[NSPressureConfiguration alloc] initWithPressureBehavior:NSPressureBehaviorPrimaryDeepClick];
    if (pressure.pressureBehavior!=NSPressureBehaviorPrimaryDeepClick) return 6;
    return 0;
}
