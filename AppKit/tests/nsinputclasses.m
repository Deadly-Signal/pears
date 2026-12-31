// SPDX-License-Identifier: MIT
#import <AppKit/NSInputContext.h>
#import <AppKit/NSInputContextHistory.h>
#import <AppKit/NSInputFeedbackManager.h>
#import <AppKit/NSInputMethodUICandidateItemLayout.h>
#import <AppKit/NSInputMethodUICandidateLayoutTraits.h>
#import <AppKit/NSInputMethodUICandidateTouchBarItemController.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSString.h>
#import <assert.h>

int main(void)
{
    NSInputContext *context = [[NSInputContext alloc] initWithClient:nil];
    assert(context != nil);
    assert(!context.hasMarkedText);

    NSInputContextHistory *history =
        [[NSInputContextHistory alloc] initWithRecipientIdentifiers:@[@"recipient"]
                                                  senderIdentifiers:@[@"sender"]];
    assert([history.recipientIdentifiers containsObject:@"recipient"]);
    assert([history.senderIdentifiers containsObject:@"sender"]);
    [history addTextEntry:@"hello" timestamp:nil senderIdentifier:@"sender"];

    NSInputMethodUICandidateLayoutTraits *traits =
        [[NSInputMethodUICandidateLayoutTraits alloc] init];
    traits.maxLengthOfLine = 320.0;
    traits.spaceBetweenCandidates = 8.0;
    assert(traits.maxLengthOfLine == 320.0);

    NSInputMethodUICandidateItemLayout *layout =
        [[NSInputMethodUICandidateItemLayout alloc] init];
    layout.identifier = @"basic";
    [layout setSizeValue:@42 key:@"width"];
    assert([[layout.cellDictionary objectForKey:@"width"] isEqual:@42]);

    NSInputMethodUICandidateTouchBarItemController *controller =
        [[NSInputMethodUICandidateTouchBarItemController alloc] init];
    assert(controller.visibleCandidates.count == 0);
    assert([NSInputFeedbackManager defaultPerformer] != nil);
    return 0;
}
