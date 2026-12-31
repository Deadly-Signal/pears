// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSText.h>

@class NSAttributedString;
@class NSDictionary;
@class NSTextContainer;

@interface NSTextView : NSText {
@private
    NSSize _textContainerInset;
    NSPoint _textContainerOrigin;
    id _layoutManager;
    id _textStorage;
    NSSize _maxBoundsSize;
    NSSize _minBoundsSize;
    unsigned int _tvFlags;
    id _sharedData;
    id _eventList;
    id _tv_dragInfo;
    NSRect _dirtyRectForDisplayWithoutLayout;
    NSRect _insertionPointRect;
    id _insertionPointRectCache;
    id _trackingArea;
    id _lastFirstMouseEvent;
    NSTextContainer *_textContainer;
    id _placeholderString;
    id _animatedPlaceholderDisplayLink;
    NSRange _adjustedSelectedRangeForActions;
    id _selectionDragCursorTimer;
    id _immediateActionGestureRecognizer;
    id _highlightIndicator;
    signed char _useTextLayoutManager;
    signed char _needsRelayout;
    signed char _liveResizeLayoutSuppression;
    id _textLayoutManager;
    id _textContentStorage;
    id _selectionView;
    id _textContentView;
    id _textBackstopView;
    id _textUnderlayView;
    NSSize _contentSize;
    id _lastUsedViewportViews;
    id _lastUsedHighlightViews;
    id _textViewportViews;
    id _cachedTextViewportViews;
    id _textHighlightViews;
    id _postTextLayoutAction;
    NSRect _currentPrintingPageFrame;
    long long _textKitCodingFlavor;
    id _textEffectView;
    signed char _processingAffordanceRequest;
    signed char __inLayout;
}

@property (nonatomic, retain) NSTextContainer *textContainer;
@property (nonatomic, copy) NSDictionary *typingAttributes;
@property (nonatomic) NSSize textContainerInset;

- (instancetype)initWithFrame:(NSRect)frame textContainer:(NSTextContainer *)container;
- (void)keyDown:(id)event;
- (void)mouseDown:(id)event;
- (void)replaceCharactersInRange:(NSRange)range withString:(NSString *)string;
- (void)pasteAsPlainText:(id)sender;
@end
