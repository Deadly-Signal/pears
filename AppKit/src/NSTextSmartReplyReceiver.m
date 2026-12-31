// SPDX-License-Identifier: MIT
#import <AppKit/NSTextSmartReplyReceiver.h>
#import <AppKit/NSTextInputContext.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSString.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char PearsSmartReplyResponseKey;

@implementation NSTextSmartReplyReceiver
- (instancetype)initWithMultiplexer:(TUIKeyboardCandidateMultiplexer *)multiplexer bundleID:(NSString *)bundleID
{
    self = [super init];
    if (self != nil) {
        _multiplexer = multiplexer;
        _bundleID = [bundleID copy];
        _isEnabled = 1;
        _displayedCandidates = @[];
        _intentionallyClosedHistories = [[NSMutableArray alloc] init];
        _passivelyClosedHistories = [[NSMutableArray alloc] init];
    }
    return self;
}
- (signed char)includesTextListMarkers { return 0; }
- (TUIKeyboardCandidateMultiplexer *)multiplexer { return _multiplexer; }
- (void)setMultiplexer:(TUIKeyboardCandidateMultiplexer *)value { _multiplexer = value; }
- (id)smartReplyContext { return _smartReplyContext; }
- (void)setSmartReplyContext:(id)value { _smartReplyContext = value; }
- (NSTextInputContext *)currentInputContext { return _currentInputContext; }
- (void)setCurrentInputContext:(NSTextInputContext *)value { _currentInputContext = value; }
- (id)lastClosedContext { return _lastClosedContext; }
- (void)setLastClosedContext:(id)value { _lastClosedContext = value; }
- (NSArray *)displayedCandidates { return _displayedCandidates; }
- (void)setDisplayedCandidates:(NSArray *)value { _displayedCandidates = [value copy] ?: @[]; }
- (id)appController { return _appController; }
- (void)setAppController:(id)value { _appController = value; }
- (NSString *)bundleID { return _bundleID; }
- (NSMutableArray *)intentionallyClosedHistories { return _intentionallyClosedHistories; }
- (void)setIntentionallyClosedHistories:(NSMutableArray *)value { _intentionallyClosedHistories = value; }
- (NSMutableArray *)passivelyClosedHistories { return _passivelyClosedHistories; }
- (void)setPassivelyClosedHistories:(NSMutableArray *)value { _passivelyClosedHistories = value; }
- (id)lastTraits { return _lastTraits; }
- (void)setLastTraits:(id)value { _lastTraits = value; }
- (signed char)allowFeedbackForCurrentSmartReplies { return _allowFeedbackForCurrentSmartReplies; }
- (void)setAllowFeedbackForCurrentSmartReplies:(signed char)value { _allowFeedbackForCurrentSmartReplies = value != 0; }
- (signed char)isEnabled { return _isEnabled; }
- (void)setIsEnabled:(signed char)value { _isEnabled = value != 0; }
- (id)writingToolsDelegate { return _writingToolsDelegate; }
- (void)setWritingToolsDelegate:(id)value { _writingToolsDelegate = value; }
- (signed char)isInWritingToolsSession { return _isInWritingToolsSession; }
- (void)setIsInWritingToolsSession:(signed char)value { _isInWritingToolsSession = value != 0; }
- (void)processTextInputContext:(NSTextInputContext *)context { _currentInputContext = context; }
- (void)handleChangeInSelectedRange:(NSRange)range offset:(NSUInteger)offset string:(NSString *)string
{
    (void)range; (void)offset;
    if (string == nil) { _displayedCandidates = @[]; return; }
    SEL selector = NSSelectorFromString(@"requestSmartReplyForString:");
    id multiplexer = (id)_multiplexer;
    if (_isEnabled && [multiplexer respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(multiplexer, selector, string);
}
- (void)handleSmartReplyResponse:(id)response requestToken:(id)token
{
    (void)token;
    objc_setAssociatedObject(self, &PearsSmartReplyResponseKey, response, OBJC_ASSOCIATION_COPY_NONATOMIC);
    if ([response isKindOfClass:[NSArray class]])
        _displayedCandidates = [response copy];
    else
        _displayedCandidates = @[];
}
- (void)willBeginWritingToolsSession:(id)session requestContexts:(id)contexts { (void)session; (void)contexts; _isInWritingToolsSession = 1; }
- (void)didBeginWritingToolsSession:(id)session contexts:(id)contexts { (void)session; (void)contexts; _isInWritingToolsSession = 1; }
- (void)didEndWritingToolsSession:(id)session accepted:(signed char)accepted { (void)session; (void)accepted; _isInWritingToolsSession = 0; }
- (void)proofreadingSession:(id)session didReceiveSuggestions:(id)suggestions processedRange:(NSRange)range inContext:(id)context finished:(signed char)finished
{
    (void)session; (void)context; (void)finished;
    if (![suggestions isKindOfClass:[NSArray class]]) {
        _displayedCandidates = @[];
        return;
    }
    if (range.location == NSNotFound || range.length > NSUIntegerMax - range.location)
        return;
    _displayedCandidates = [suggestions copy];
    SEL selector = NSSelectorFromString(@"setCandidates:");
    id multiplexer = (id)_multiplexer;
    if (_isEnabled && [multiplexer respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(multiplexer, selector, _displayedCandidates);
}
- (void)proofreadingSession:(id)session didUpdateState:(long long)state forSuggestionWithUUID:(id)uuid inContext:(id)context
{
    (void)session; (void)state; (void)uuid; (void)context;
}
- (void)compositionSession:(id)session didReceiveText:(id)text replacementRange:(NSRange)range inContext:(id)context finished:(signed char)finished
{
    (void)session; (void)range; (void)context; (void)finished;
    if ([_currentInputContext respondsToSelector:@selector(insertText:)])
        ((void (*)(id, SEL, id))objc_msgSend)(_currentInputContext, @selector(insertText:), text);
}
- (void)dealloc { _writingToolsDelegate = nil; _currentInputContext = nil; }
@end
