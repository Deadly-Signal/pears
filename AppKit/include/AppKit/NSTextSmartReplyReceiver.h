// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSWritingToolsCoordinator.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSRange.h>
@class NSArray;
@class NSMutableArray;
@class NSString;
@class NSTextInputContext;
@class TITextInputTraits;
@class TUIKeyboardCandidateMultiplexer;
@class _NSTextSmartReplyContext;
@class _NSTextSmartReplyLastClosedContext;
@protocol NSTextSmartReplyAppController;
@interface NSTextSmartReplyReceiver : NSObject {
@private
    signed char _isEnabled;
    signed char _isInWritingToolsSession;
    signed char _allowFeedbackForCurrentSmartReplies;
    NSTextInputContext *_currentInputContext;
    id _writingToolsDelegate;
    TUIKeyboardCandidateMultiplexer *_multiplexer;
    _NSTextSmartReplyContext *_smartReplyContext;
    _NSTextSmartReplyLastClosedContext *_lastClosedContext;
    NSArray *_displayedCandidates;
    id<NSTextSmartReplyAppController> _appController;
    NSString *_bundleID;
    NSMutableArray *_intentionallyClosedHistories;
    NSMutableArray *_passivelyClosedHistories;
    TITextInputTraits *_lastTraits;
}
@property (readonly, nonatomic) signed char includesTextListMarkers;
@property (retain, nonatomic) TUIKeyboardCandidateMultiplexer *multiplexer;
@property (retain, nonatomic) _NSTextSmartReplyContext *smartReplyContext;
@property (retain, nonatomic) NSTextInputContext *currentInputContext;
@property (retain, nonatomic) _NSTextSmartReplyLastClosedContext *lastClosedContext;
@property (retain, nonatomic) NSArray *displayedCandidates;
@property (retain, nonatomic) id<NSTextSmartReplyAppController> appController;
@property (readonly, nonatomic) NSString *bundleID;
@property (retain, nonatomic) NSMutableArray *intentionallyClosedHistories;
@property (retain, nonatomic) NSMutableArray *passivelyClosedHistories;
@property (retain, nonatomic) TITextInputTraits *lastTraits;
@property (nonatomic) signed char allowFeedbackForCurrentSmartReplies;
@property (nonatomic) signed char isEnabled;
@property (weak, nonatomic) id writingToolsDelegate;
@property (nonatomic) signed char isInWritingToolsSession;
- (instancetype)initWithMultiplexer:(TUIKeyboardCandidateMultiplexer *)multiplexer bundleID:(NSString *)bundleID;
- (void)processTextInputContext:(NSTextInputContext *)context;
- (void)handleChangeInSelectedRange:(NSRange)range offset:(NSUInteger)offset string:(NSString *)string;
- (void)handleSmartReplyResponse:(id)response requestToken:(id)token;
- (void)willBeginWritingToolsSession:(id)session requestContexts:(id)contexts;
- (void)didBeginWritingToolsSession:(id)session contexts:(id)contexts;
- (void)didEndWritingToolsSession:(id)session accepted:(signed char)accepted;
- (void)compositionSession:(id)session didReceiveText:(id)text replacementRange:(NSRange)range inContext:(id)context finished:(signed char)finished;
- (void)proofreadingSession:(id)session didReceiveSuggestions:(id)suggestions processedRange:(NSRange)range inContext:(id)context finished:(signed char)finished;
- (void)proofreadingSession:(id)session didUpdateState:(long long)state forSuggestionWithUUID:(id)uuid inContext:(id)context;
@end
