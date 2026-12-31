// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <Foundation/NSRange.h>

@class NSArray;
@class NSMutableArray;
@class NSMutableDictionary;
@class NSMapTable;
@class NSWritingToolsCoordinatorAnimationParameters;
@class _NSWritingToolsData;
@class _NSTextViewTextEffectsData;
@class _WTTextEffectView;

@protocol NSWritingToolsCoordinatorDelegate <NSObject>
@optional
- (void)writingToolsCoordinator:(id)coordinator willChangeToState:(NSInteger)state;
- (NSView *)writingToolsCoordinator:(id)coordinator effectContainerViewForView:(NSView *)view;
- (NSArray *)writingToolsCoordinator:(id)coordinator decorationContainerViewsForView:(NSView *)view;
- (void)writingToolsCoordinator:(id)coordinator updateRange:(NSRange)range withText:(id)text reason:(NSInteger)reason forContextWithIdentifier:(id)identifier;
@end

@interface NSWritingToolsCoordinator : NSObject {
@private
    struct { unsigned int willChangeToState:1; unsigned int requestsEffectContainerView:1; unsigned int decorationContainerViews:1; } _delegateRespondsTo;
    id _queue;
    signed char _includesTextListMarkers;
    signed char _cachedEnclosingViewPostFrameChangeNotifications;
    long long _state;
    NSView *_effectContainerView;
    NSView *_decorationContainerView;
    NSMapTable *__writingToolsContextTable;
    id<NSWritingToolsCoordinatorDelegate> _delegate;
    NSView *_view;
    long long _preferredBehavior;
    unsigned long long _preferredResultOptions;
    _NSWritingToolsData *_writingToolsData;
    _NSTextViewTextEffectsData *_textEffectsData;
    _WTTextEffectView *_textEffectView;
    NSMutableDictionary *_effectPreviewCounts;
    long long _lastAppliedAnimation;
    NSWritingToolsCoordinatorAnimationParameters *_inFlightReplacementAnimationParameters;
    NSMutableArray *_visibleSuggestions;
}
@property (weak, nonatomic) id<NSWritingToolsCoordinatorDelegate> delegate;
@property (weak, nonatomic) NSView *view;
@property (readonly) long long state;
@property long long preferredBehavior;
@property (readonly) long long behavior;
@property unsigned long long preferredResultOptions;
@property (readonly) unsigned long long resultOptions;
@property signed char includesTextListMarkers;
@property (weak) NSView *effectContainerView;
@property (weak) NSView *decorationContainerView;
+ (signed char)isWritingToolsAvailable;
- (instancetype)initWithDelegate:(id<NSWritingToolsCoordinatorDelegate>)delegate;
- (unsigned long long)allowedWritingToolsResultOptions;
- (id)currentText;
- (id)currentTextForContextID:(id)identifier;
- (void)stopWritingTools;
- (void)updateRange:(NSRange)range withText:(id)text reason:(long long)reason forContextWithIdentifier:(id)identifier;
- (void)willBeginWritingToolsSession:(id)session requestContexts:(id)contexts;
- (void)didBeginWritingToolsSession:(id)session contexts:(id)contexts;
- (void)didEndWritingToolsSession:(id)session accepted:(signed char)accepted;
- (void)compositionSession:(id)session didReceiveText:(id)text replacementRange:(NSRange)range inContext:(id)context finished:(signed char)finished;
- (void)proofreadingSession:(id)session didReceiveSuggestions:(id)suggestions processedRange:(NSRange)range inContext:(id)context finished:(signed char)finished;
- (void)proofreadingSession:(id)session didUpdateState:(long long)state forSuggestionWithUUID:(id)uuid inContext:(id)context;
- (void)writingToolsSession:(id)session didReceiveAction:(long long)action;
- (void)textPreviewForRect:(NSRect)rect completion:(id)completion;
- (void)textPreviewsForChunk:(id)chunk completion:(id)completion;
@end
