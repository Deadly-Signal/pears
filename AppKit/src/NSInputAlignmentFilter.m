// SPDX-License-Identifier: MIT
#import <AppKit/NSInputAlignmentFilter.h>
#import <Foundation/NSNumber.h>
#include <math.h>

@implementation NSInputAlignmentFilter
// TODO: Populate guide/reference slots when the input event backend exposes them.
+ (unsigned long long)filterInputEventMask { return 0; }
+ (unsigned long long)inputEventMask { return 0; }
- (BOOL)alignDistance:(NSPoint)distance
{
    return isfinite(distance.x) && isfinite(distance.y) &&
        ([self alignHorizontalDistance:distance.x] ||
         [self alignVerticalDistance:distance.y]);
}
- (BOOL)alignHorizontalDistance:(double)distance
{
    return isfinite(distance) && distance == 0.0;
}
- (BOOL)alignVerticalDistance:(double)distance
{
    return isfinite(distance) && distance == 0.0;
}
- (void)filterActionInputUsingPanRecognizer:(id)recognizer { (void)recognizer; }
- (void)filterInputEvent:(id)event { (void)event; }
- (void)updateWithEvent:(id)event { (void)event; }
- (void)updateWithPanRecognizer:(id)recognizer { (void)recognizer; }
- (BOOL)processAlignment:(NSPoint)alignment ofReference:(id)reference againstGuide:(id)guide
{
    (void)reference;
    (void)guide;
    return [self alignDistance:alignment];
}
- (BOOL)processHorizontalAlignment:(double)alignment ofReference:(id)reference
             againstVerticalGuide:(id)guide
{
    (void)reference;
    (void)guide;
    return [self alignHorizontalDistance:alignment];
}
- (BOOL)processVerticalAlignment:(double)alignment ofReference:(id)reference
           againstHorizontalGuide:(id)guide
{
    (void)reference;
    (void)guide;
    return [self alignVerticalDistance:alignment];
}
@end
