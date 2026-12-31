// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSScrollerImp.h>

@class NSScrollView;
@class NSTimer;
@class NSTrackingArea;
@protocol NSScrollerImpPairDelegate <NSObject>
@end

@interface NSScrollerImpPair : NSObject {
@private
    NSScrollView *_scrollView;
    id<NSScrollerImpPairDelegate> _delegate;
    NSScrollerImp *_verticalScrollerImp;
    NSScrollerImp *_horizontalScrollerImp;
    long long _scrollerStyle;
    NSTimer *_overlayScrollerHideTimer;
    NSTrackingArea *_contentViewTrackingArea;
    NSPoint _lastMouseInContentPoint;
    struct {
        unsigned int isFlippedFlag:1;
        unsigned int wantsToFlashOverlayScrollers:1;
        unsigned int windowIsVisible:1;
        unsigned int inScrollGestureFlag:1;
        unsigned int scrollerKnobStyleFlag:2;
        unsigned int scrollerFlashPending:1;
        unsigned int overlayScrollerStateLocked:1;
        unsigned int inVertScroller:1;
        unsigned int inHorzScroller:1;
        unsigned int areScrollersCatchable:1;
        unsigned int shouldFadeCaughtScroller:1;
        unsigned int reserved:20;
    } _flags;
}
@property (nonatomic, weak) NSScrollView *scrollView;
@property (nonatomic, weak) id<NSScrollerImpPairDelegate> delegate;
@property (nonatomic, retain) NSScrollerImp *verticalScrollerImp;
@property (nonatomic, retain) NSScrollerImp *horizontalScrollerImp;
@property (nonatomic, getter=isFlipped) BOOL flipped;
@property (nonatomic) NSScrollerStyle scrollerStyle;
@property (nonatomic) NSScrollerKnobStyle scrollerKnobStyle;
@property (nonatomic, readonly) BOOL overlayScrollersShown;
@property (nonatomic, copy) NSColor *scrollerKnobColor;
@property (nonatomic, copy) NSColor *scrollerTrackColor;
@property (nonatomic, readonly, getter=isInScrollGesture) BOOL inScrollGesture;
- (void)beginScrollGesture;
- (void)endScrollGesture;
- (void)cancelScrollGesture;
- (void)contentAreaScrolled;
- (void)contentAreaDidResize;
- (void)contentAreaDidHide;
- (void)contentAreaDidUnhide;
- (void)contentAreaWillDraw;
- (void)flashScrollers;
- (void)hideOverlayScrollers;
- (void)endTrackingInScrollerImp:(NSScrollerImp *)imp;
@end
