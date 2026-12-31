// SPDX-License-Identifier: MIT
#import <AppKit/NSInputAlignmentFilter.h>
#import <Foundation/NSNumber.h>

@implementation NSInputAlignmentFilter
// TODO: Implement event velocity filtering, snap-distance decisions, and
// periodic recognizer updates after the event backend is available.
+ (unsigned long long)filterInputEventMask { return 0; }
+ (unsigned long long)inputEventMask { return 0; }
- (BOOL)alignDistance:(NSPoint)distance { (void)distance; return NO; }
- (BOOL)alignHorizontalDistance:(double)distance { (void)distance; return NO; }
- (BOOL)alignVerticalDistance:(double)distance { (void)distance; return NO; }
- (void)filterActionInputUsingPanRecognizer:(id)recognizer { (void)recognizer; }
- (void)filterInputEvent:(id)event { (void)event; }
- (void)updateWithEvent:(id)event { (void)event; }
- (void)updateWithPanRecognizer:(id)recognizer { (void)recognizer; }
- (BOOL)processAlignment:(NSPoint)alignment ofReference:(id)reference againstGuide:(id)guide
{
    (void)alignment;
    (void)reference;
    (void)guide;
    return NO;
}
- (BOOL)processHorizontalAlignment:(double)alignment ofReference:(id)reference
             againstVerticalGuide:(id)guide
{
    (void)alignment;
    (void)reference;
    (void)guide;
    return NO;
}
- (BOOL)processVerticalAlignment:(double)alignment ofReference:(id)reference
           againstHorizontalGuide:(id)guide
{
    (void)alignment;
    (void)reference;
    (void)guide;
    return NO;
}
@end
