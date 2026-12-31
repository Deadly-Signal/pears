// SPDX-License-Identifier: MIT
#import <AppKit/NSSpaceTouchBarItem.h>
#import <AppKit/NSStepperTouchBarItem.h>
#import <AppKit/NSTouchBarInputMethodCandidate.h>
#import <AppKit/NSTouchBarInputMethodCandidateList.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
int main(void) {
    NSSpaceTouchBarItem *space = [NSSpaceTouchBarItem largeFixedSpace];
    if (space.minimumWidth != space.maximumWidth || space.minimumWidth <= 0) return 1;
    NSSpaceTouchBarItem *flex = [NSSpaceTouchBarItem flexibleSpace];
    if (flex.minimumWidth != 0 || flex.maximumWidth < 100000) return 2;
    NSStepperTouchBarItem *stepper = [[NSStepperTouchBarItem alloc] initWithIdentifier:@"step"];
    stepper.minValue = 2; stepper.maxValue = 8; stepper.value = 10;
    if (stepper.value != 8 || stepper.view == nil) return 3;
    stepper.value = -4;
    if (stepper.value != 2) return 4;
    NSTouchBarInputMethodCandidate *candidate = [[NSTouchBarInputMethodCandidate alloc] initWithTitle:@"candidate" annotation:@"note"];
    candidate.identifier = 42; candidate.surface = @"surface";
    if (![candidate.title isEqual:@"candidate"] || ![candidate.stringIdentifier isEqual:@"42"] || !candidate.canCacheSize) return 5;
    NSTouchBarInputMethodCandidateList *list = [[NSTouchBarInputMethodCandidateList alloc] initWithCandidates:@[candidate] listType:3];
    list.numberOfFixedWidthCandidates = 1;
    if (list.list.count != 1 || list.listType != 3 || list.numberOfFixedWidthCandidates != 1) return 6;
    return 0;
}
