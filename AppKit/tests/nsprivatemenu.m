// SPDX-License-Identifier: MIT
#import <AppKit/NSBindingSelectionMarker.h>
#import <AppKit/NSCandidateBarCompositeCandidate.h>
#import <AppKit/NSMenuContext.h>
#import <AppKit/NSServiceFilter.h>
#import <assert.h>

int main(void) {
    NSBindingSelectionMarker *marker = [NSBindingSelectionMarker multipleValuesSelectionMarker];
    assert(marker == [NSBindingSelectionMarker multipleValuesSelectionMarker]);
    NSCandidateBarCompositeCandidate *candidate = [[NSCandidateBarCompositeCandidate alloc]
        initWithImage:nil attributedString:[[NSAttributedString alloc] initWithString:@"candidate"]
        spacing:2.0 isSimpleCandidate:YES isEmojiCandidate:NO];
    assert(candidate.hasContent && candidate.isSimpleCandidate && candidate.spacing == 2.0);
    _NSMenuContext *context = [[_NSMenuContext alloc] init];
    context.requiresSelection = YES;
    assert(context.requiresSelection);
    _NSServiceFilter *filter = [[_NSServiceFilter alloc] init];
    assert(!filter.hasDataDetectorTypes);
    return 0;
}
