// SPDX-License-Identifier: MIT
#import <AppKit/NSWritingToolsCoordinator.h>
#import <AppKit/NSWritingToolsCoordinatorContext.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char PearsWritingCoordinatorTextKey;
static char PearsWritingCoordinatorSessionKey;

@implementation NSWritingToolsCoordinator
+ (signed char)isWritingToolsAvailable
{
    return NSClassFromString(@"WTWritingToolsSession") != Nil;
}
- (instancetype)initWithDelegate:(id<NSWritingToolsCoordinatorDelegate>)delegate
{
    self = [super init];
    if (self != nil) {
        _delegate = delegate;
        __writingToolsContextTable = [NSMapTable strongToStrongObjectsMapTable];
        _effectPreviewCounts = [[NSMutableDictionary alloc] init];
        _visibleSuggestions = [[NSMutableArray alloc] init];
        _state = 0;
        _preferredBehavior = 0;
        _preferredResultOptions = 0;
        _delegateRespondsTo.willChangeToState =
            [delegate respondsToSelector:@selector(writingToolsCoordinator:willChangeToState:)];
        _delegateRespondsTo.requestsEffectContainerView =
            [delegate respondsToSelector:@selector(writingToolsCoordinator:effectContainerViewForView:)];
        _delegateRespondsTo.decorationContainerViews =
            [delegate respondsToSelector:@selector(writingToolsCoordinator:decorationContainerViewsForView:)];
    }
    return self;
}
- (id)delegate { return _delegate; }
- (void)setDelegate:(id<NSWritingToolsCoordinatorDelegate>)delegate
{
    _delegate = delegate;
    _delegateRespondsTo.willChangeToState = [delegate respondsToSelector:@selector(writingToolsCoordinator:willChangeToState:)];
    _delegateRespondsTo.requestsEffectContainerView = [delegate respondsToSelector:@selector(writingToolsCoordinator:effectContainerViewForView:)];
    _delegateRespondsTo.decorationContainerViews = [delegate respondsToSelector:@selector(writingToolsCoordinator:decorationContainerViewsForView:)];
}
- (NSView *)view { return _view; }
- (void)setView:(NSView *)view { _view = view; }
- (void)_setView:(NSView *)view { _view = view; }
- (long long)state { return _state; }
- (long long)preferredBehavior { return _preferredBehavior; }
- (void)setPreferredBehavior:(long long)value { _preferredBehavior = value; }
- (long long)behavior { return _preferredBehavior; }
- (unsigned long long)preferredResultOptions { return _preferredResultOptions; }
- (void)setPreferredResultOptions:(unsigned long long)value { _preferredResultOptions = value; }
- (unsigned long long)resultOptions { return [self allowedWritingToolsResultOptions] & _preferredResultOptions; }
- (unsigned long long)allowedWritingToolsResultOptions { return _preferredResultOptions; }
- (signed char)includesTextListMarkers { return _includesTextListMarkers; }
- (void)setIncludesTextListMarkers:(signed char)value { _includesTextListMarkers = value != 0; }
- (NSView *)effectContainerView { return _effectContainerView; }
- (void)setEffectContainerView:(NSView *)view { _effectContainerView = view; }
- (NSView *)decorationContainerView { return _decorationContainerView; }
- (void)setDecorationContainerView:(NSView *)view { _decorationContainerView = view; }
- (NSMapTable *)_writingToolsContextTable { return __writingToolsContextTable; }
- (id)writingToolsData { return _writingToolsData; }
- (void)setWritingToolsData:(id)value { _writingToolsData = value; }
- (id)textEffectsData { return _textEffectsData; }
- (void)setTextEffectsData:(id)value { _textEffectsData = value; }
- (id)textEffectView { return _textEffectView; }
- (void)setTextEffectView:(id)value { _textEffectView = value; }
- (id)effectPreviewCounts { return _effectPreviewCounts; }
- (void)setEffectPreviewCounts:(id)value { _effectPreviewCounts = value; }
- (long long)lastAppliedAnimation { return _lastAppliedAnimation; }
- (void)setLastAppliedAnimation:(long long)value { _lastAppliedAnimation = value; }
- (id)inFlightReplacementAnimationParameters { return _inFlightReplacementAnimationParameters; }
- (void)setInFlightReplacementAnimationParameters:(id)value { _inFlightReplacementAnimationParameters = value; }
- (id)visibleSuggestions { return _visibleSuggestions; }
- (void)setVisibleSuggestions:(id)value { _visibleSuggestions = value; }
- (signed char)cachedEnclosingViewPostFrameChangeNotifications { return _cachedEnclosingViewPostFrameChangeNotifications; }
- (void)setCachedEnclosingViewPostFrameChangeNotifications:(signed char)value { _cachedEnclosingViewPostFrameChangeNotifications = value; }
- (id)currentText { return objc_getAssociatedObject(self, &PearsWritingCoordinatorTextKey); }
- (id)currentTextForContextID:(id)identifier
{
    NSWritingToolsCoordinatorContext *context = [__writingToolsContextTable objectForKey:identifier];
    return context.attributedString;
}
- (void)updateRange:(NSRange)range withText:(id)text reason:(long long)reason forContextWithIdentifier:(id)identifier
{
    (void)range; (void)reason;
    objc_setAssociatedObject(self, &PearsWritingCoordinatorTextKey, text, OBJC_ASSOCIATION_COPY_NONATOMIC);
    if ([_delegate respondsToSelector:@selector(writingToolsCoordinator:updateRange:withText:reason:forContextWithIdentifier:)])
        [_delegate writingToolsCoordinator:self updateRange:range withText:text reason:reason forContextWithIdentifier:identifier];
}
- (void)willBeginWritingToolsSession:(id)session requestContexts:(id)contexts
{
    (void)session;
    if ([contexts isKindOfClass:[NSArray class]]) {
        for (NSWritingToolsCoordinatorContext *context in contexts)
            if (context.identifier != nil) [__writingToolsContextTable setObject:context forKey:context.identifier];
    }
}
- (void)didBeginWritingToolsSession:(id)session contexts:(id)contexts
{
    objc_setAssociatedObject(self, &PearsWritingCoordinatorSessionKey, session, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _state = 1;
    if (_delegateRespondsTo.willChangeToState)
        [_delegate writingToolsCoordinator:self willChangeToState:_state];
    [self willBeginWritingToolsSession:session requestContexts:contexts];
}
- (void)didEndWritingToolsSession:(id)session accepted:(signed char)accepted
{
    (void)session; (void)accepted;
    objc_setAssociatedObject(self, &PearsWritingCoordinatorSessionKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [__writingToolsContextTable removeAllObjects];
    _state = 0;
    if (_delegateRespondsTo.willChangeToState)
        [_delegate writingToolsCoordinator:self willChangeToState:_state];
}
- (void)stopWritingTools { [self didEndWritingToolsSession:nil accepted:0]; }
- (void)compositionSession:(id)session didReceiveText:(id)text replacementRange:(NSRange)range inContext:(id)context finished:(signed char)finished
{
    (void)session; (void)finished;
    id identifier = [context respondsToSelector:@selector(identifier)] ? [context identifier] : nil;
    [self updateRange:range withText:text reason:0 forContextWithIdentifier:identifier];
}
- (void)proofreadingSession:(id)session didReceiveSuggestions:(id)suggestions processedRange:(NSRange)range inContext:(id)context finished:(signed char)finished
{
    (void)session; (void)range; (void)context; (void)finished;
    if ([suggestions isKindOfClass:[NSArray class]]) [_visibleSuggestions addObjectsFromArray:suggestions];
}
- (void)proofreadingSession:(id)session didUpdateState:(long long)state forSuggestionWithUUID:(id)uuid inContext:(id)context
{
    (void)session; (void)state; (void)uuid; (void)context;
}
- (void)writingToolsSession:(id)session didReceiveAction:(long long)action { (void)session; (void)action; }
- (void)_performReplaceWithSourceRange:(NSRange)range destinationColor:(id)color inContext:(id)context changeBlock:(id)changeBlock completionBlock:(id)completionBlock
{
    (void)range; (void)color; (void)context;
    // TODO: Connect to NSTextView's private undo/animation transaction when
    // that API is available; the public fallback executes both callbacks once.
    if (changeBlock != nil) ((void (^)(void))changeBlock)();
    if (completionBlock != nil) ((void (^)(void))completionBlock)();
}
- (void)textPreviewForRect:(NSRect)rect completion:(id)completion { (void)rect; if (completion != nil) ((void (^)(id))completion)(nil); }
- (void)textPreviewsForChunk:(id)chunk completion:(id)completion { (void)chunk; if (completion != nil) ((void (^)(id))completion)(@[]); }
- (void)dealloc { [self stopWritingTools]; }
@end
