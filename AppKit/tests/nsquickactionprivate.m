// SPDX-License-Identifier: MIT
#import <AppKit/NSQuickAction.h>
#import <AppKit/NSQuickActionValidator.h>
#import <AppKit/NSLocalizedIndexedCollation.h>
#import <AppKit/NSWindowTransformAnimation.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSString.h>
#include <assert.h>

int main(void) {
    _NSQuickAction *action = [[_NSQuickAction alloc] initForPresentation:nil identifier:@"sample"];
    assert([action.identifier isEqualToString:@"sample"]);
    assert(!action.canRevealInFinder);
    _NSQuickActionValidator *validator = [[_NSQuickActionValidator alloc] init];
    [validator setUnvalidatedQuickActions:[NSSet setWithObject:action]];
    assert(validator.unvalidatedQuickActions.count == 1);
    _NSLocalizedIndexedCollation *collation = [_NSLocalizedIndexedCollation currentCollation];
    assert([collation sectionTitleIndexForTitle:@"Apple"] > 0);
    _NSWindowTransformAnimation *animation = [[_NSWindowTransformAnimation alloc]
        initWithWindow:nil animatingWindow:nil type:0 interruptingAnimation:nil];
    animation._scaleAmount = 1.5;
    assert(animation._scaleAmount == 1.5);
    return 0;
}
