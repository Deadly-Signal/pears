// SPDX-License-Identifier: MIT
#import <AppKit/NSInputAlignmentController.h>
#import <AppKit/NSInputAlignmentGuide.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>

int main(void)
{
    NSArray *guides = [NSInputAlignmentGuide guidesBorderingRect:
        NSMakeRect(2.0, 3.0, 10.0, 20.0)];
    if (guides.count != 4)
        return 1;
    NSInputAlignmentGuide *guide = [NSInputAlignmentGuide
        guideWithType:3 referenceValues:@[@1.0, @2.0]];
    if (guide.guideType != 3 || guide.referenceValues.count != 2)
        return 2;
    NSInputAlignmentController *controller = [[NSInputAlignmentController alloc] init];
    return !NSEqualPoints([NSInputAlignmentController alignmentDeltaFromMatches:@[]],
                          NSZeroPoint) || controller == nil;
}
