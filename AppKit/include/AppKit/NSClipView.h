// SPDX-License-Identifier: MIT
#pragma once

// NSView and NSClipView each have a Tahoe background-color ivar. Clang
// rejects duplicate inherited names, so NSView uses a private spelling for
// this declaration context while retaining its own runtime ivar name elsewhere.
#define PEARS_NSView_BACKGROUND_COLOR_SHADOWED 1
#import <AppKit/NSView.h>
#import <AppKit/NSEdgeInsets.h>
#import <AppKit/NSEvent.h>
#undef PEARS_NSView_BACKGROUND_COLOR_SHADOWED

@class NSColor;
@class NSCursor;
@class NSScrollAnimationHelper;

// Tahoe 26.7 x86-64 storage order. The first subclass field starts at 0x218,
// immediately after NSView's complete 536-byte instance layout.
@interface NSClipView : NSView {
@private
    NSView *_docView;                                      // 0x218
    NSRect _docRect;                                       // 0x220
    NSPoint _scrollVelocity;                               // 0x240
    NSEdgeInsets _contentInsets;                           // 0x250
    NSSize _contentSize;                                   // 0x270
    NSColor *_backgroundColor;                             // 0x280
    NSRect _oldDocFrame;                                   // 0x288
    NSCursor *_cursor;                                     // 0x2a8
    NSScrollAnimationHelper *_scrollAnimationHelper;       // 0x2b0
    signed char _automaticallyAdjustsContentInsets;        // 0x2b8
    struct {
        unsigned int reflectScroll:1;
        unsigned int usedByCell:1;
        unsigned int scrollClipTo:1;
        unsigned int noCopyOnScroll:1;
        unsigned int drawsBackground:1;
        unsigned int scrollInProgress:1;
        unsigned int skipRemoveSuperviewCheck:1;
        unsigned int animateCurrentScroll:1;
        unsigned int canAnimateScrolls:1;
        unsigned int nextScrollRelativeToCurrentPosition:1;
        unsigned int viewBoundsChangedOverridden:1;
        unsigned int viewFrameChangedOverridden:1;
        unsigned int documentViewAlignment:4;
        unsigned int dontConstrainScroll:1;
        unsigned int :4;
        unsigned int showOverlayScrollersForScrollStep:1;
        unsigned int scrollerKnobFlashSpecifier:2;
        unsigned int drawsContentShadow:1;
        unsigned int dontConstrainBoundsChange:1;
        unsigned int isScrollDueToUserAction:1;
        unsigned int automaticallyCalculateContentSize:1;
    } _cvFlags;                                            // 0x2bc
    void (^__scrollCompletionHandler)(void);               // 0x2c0
}

@property (nonatomic, retain) NSView *documentView;
@property (nonatomic, readonly) NSRect documentRect;
@property (nonatomic, readonly) NSRect documentVisibleRect;
@property (nonatomic) NSEdgeInsets contentInsets;
@property (nonatomic) NSEdgeInsets contentInset;
@property (nonatomic) NSSize contentSize;
@property (nonatomic) NSPoint scrollVelocity;
@property (nonatomic) signed char drawsContentShadow;
@property (nonatomic) signed char automaticallyAdjustsContentInsets;
@property (nonatomic) signed char automaticallyCalculatesContentSize;
@property (nonatomic, copy) NSColor *backgroundColor;
@property (nonatomic) signed char drawsBackground;
@property (nonatomic) signed char copiesOnScroll;
@property (nonatomic, retain) NSCursor *documentCursor;
- (void)scrollToPoint:(NSPoint)point;
- (void)_immediateScrollToPoint:(NSPoint)point;
- (BOOL)_scrollTo:(NSPoint)point animate:(signed char)animate;
- (BOOL)_scrollTo:(NSPoint)point;
- (BOOL)autoscroll:(NSEvent *)event;
- (BOOL)scrollRectToVisible:(NSRect)rect;
- (NSPoint)constrainScrollPoint:(NSPoint)point;
- (NSPoint)_pixelAlignProposedScrollPosition:(NSPoint)position;
- (void)_alignCoords;
- (void)_animatedScrollToPoint:(NSPoint)point;
- (NSPoint)_animatingScrollTargetOrigin;
- (signed char)_canAnimateScrolls;
- (void)_setCanAnimateScrolls:(signed char)flag;
- (void)_setAnimationCompletionHandler:(void (^)(void))handler;
- (signed char)_isAnimatingScroll;
- (void)_updateOverhangSubviewsIfNeeded;
- (NSArray *)_overhangSubviews;
- (void)_removeOverhangSubviewsIfNeeded;
- (void)_finishAnimationGeneration:(unsigned long long)generation step:(NSUInteger)step;
- (void)_setDocumentViewAlignment:(unsigned long long)alignment;
- (void)_setDontConstrainScroll:(signed char)flag;
- (NSRect)constrainBoundsRect:(NSRect)rect;
- (void)_pinDocRect;
- (void)_reflectDocumentViewBoundsChange;
- (void)_selfBoundsChanged;
- (void)scrollWheel:(NSEvent *)event;
- (void)setBoundsOrigin:(NSPoint)origin;
- (NSRect)bounds;
@end
