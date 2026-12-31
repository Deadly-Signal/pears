// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSRange.h>

@class NSArray;
@class NSDictionary;
@class NSAttributedString;
@class NSView;
@protocol NSTextCheckingClient <NSObject>
@end

@interface NSTextCheckingController : NSObject {
@private
    id _client;
    NSView *_correctingView;
    NSView *_completingView;
    NSArray *_smartLinkLocations;
    NSArray *_textCheckingChangeLocations;
    NSArray *_textCheckingScheduledRanges;
    NSArray *_correctionIndicatorUnderlineRanges;
    NSAttributedString *_annotatedStringForHandlingResults;
    id _performTextChecking;
    void *_bubbleTimer;
    id _correctionIndicatorUnderlineTimer;
    NSRange _bubbleRange;
    NSRange _spellingFromMenuRange;
    NSRange _temporaryCorrectionRange;
    NSRange _previousConsideredRange;
    NSRange _previousSelectedRange;
    unsigned long long _previousCheckingSequenceNumber;
    unsigned long long _prechangeCheckingSequenceNumber;
    unsigned long long _candidateSequenceNumber;
    long long _spellCheckerDocumentTag;
    long long _offsetForHandlingResults;
    long long _grammarCheckingSequenceNumber;
    struct { unsigned int startOfTextReplaced:1; unsigned int startOfTextReplacedRecently:1; unsigned int pendingMarkForTextCheckingAfterChange:1; unsigned int scheduleTextCheckingQuickly:1; unsigned int textHasBeenEdited:1; unsigned int correctingText:1; unsigned int checkSpellingInFlight:1; unsigned int pendingCandidateUpdate:1; unsigned int registeredForNotifications:1; unsigned int generatingMenu:1; unsigned int globalAutomaticSpellingCorrectionEnabled:1; unsigned int globalAutomaticSpellCheckingEnabled:1; unsigned int globalAutomaticGrammarCheckingEnabled:1; unsigned int globalAutomaticDataDetectionEnabled:1; unsigned int globalAutomaticLinkDetectionEnabled:1; unsigned int globalAutomaticQuoteSubstitutionEnabled:1; unsigned int globalAutomaticDashSubstitutionEnabled:1; unsigned int globalAutomaticSmartInsertDeleteEnabled:1; unsigned int globalAutomaticTextReplacementEnabled:1; unsigned int globalAutomaticTextCompletionEnabled:1; unsigned int globalAutomaticInlinePredictionEnabled:1; unsigned int clientIsAsynchronous:1; unsigned int usesStringAnnotations:1; unsigned int startOfTextReplacedByPostEditing:1; unsigned int clientIsBridged:1; unsigned int clientRecentlyReplacedCompletionPrefix:1; unsigned int suppressClientChecking:1; unsigned int reserved:5; } _tccFlags;
    struct { unsigned int respondsToAutocorrectionType:1; unsigned int respondsToSpellCheckingType:1; unsigned int respondsToGrammarCheckingType:1; unsigned int respondsToSmartQuotesType:1; unsigned int respondsToSmartDashesType:1; unsigned int respondsToSmartInsertDeleteType:1; unsigned int respondsToTextReplacementType:1; unsigned int respondsToDataDetectionType:1; unsigned int respondsToLinkDetectionType:1; unsigned int respondsToTextCompletionType:1; unsigned int respondsToSetAutocorrectionType:1; unsigned int respondsToSetSpellCheckingType:1; unsigned int respondsToSetGrammarCheckingType:1; unsigned int respondsToSetSmartQuotesType:1; unsigned int respondsToSetSmartDashesType:1; unsigned int respondsToSetSmartInsertDeleteType:1; unsigned int respondsToSetTextReplacementType:1; unsigned int respondsToSetDataDetectionType:1; unsigned int respondsToSetLinkDetectionType:1; unsigned int respondsToSetTextCompletionType:1; unsigned int respondsToAutomaticLanguageDetectionEnabled:1; unsigned int respondsToSelectedRanges:1; unsigned int respondsToIsSelectable:1; unsigned int respondsToIsEditable:1; unsigned int respondsToIsRichText:1; unsigned int respondsToLayoutOrientation:1; unsigned int respondsToReplaceWithReplacementRange:1; unsigned int respondsToLacksAnnotatedString:1; unsigned int respondsToSuppressTextCheckingAdaptation:1; unsigned int respondsToUpdateCandidates:1; unsigned int respondsToCheckTextInRange:1; unsigned int respondsToHandleTextCheckingResults:1; } _tccClientFlags;
    struct { unsigned int respondsToInlinePredictionType:1; unsigned int respondsToMathExpressionCompletionType:1; unsigned int respondsToBeginShowingCorrectionIndicatorUnderlines:1; unsigned int respondsToEndShowingCorrectionIndicatorUnderlines:1; unsigned int respondsToFinalSentenceRange:1; unsigned int respondsToSetSoftSpaceRange:1; unsigned int reserved:27; } _tccClientFlags2;
}
@property (nonatomic, readonly) id<NSTextCheckingClient> client;
@property long long spellCheckerDocumentTag;
- (instancetype)initWithClient:(id)client;
- (void)invalidate;
- (void)checkTextInRange:(NSRange)range types:(unsigned long long)types options:(NSDictionary *)options;
- (void)performPendingTextChecking;
- (void)_scheduleTextCheckingForRange:(NSRange)range;
- (void)_markForTextCheckingAfterChange;
- (void)removeAnnotation:(id)annotation;
- (void)removeAnnotation:(id)annotation range:(NSRange)range offset:(unsigned long long)offset;
- (void)changeSpelling:(id)sender;
- (void)ignoreSpelling:(id)sender;
- (void)showGuessPanel:(id)sender;
- (id)menuAtIndex:(NSUInteger)index clickedOnSelection:(BOOL)selection effectiveRange:(NSRange *)range;
@end
