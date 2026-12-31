// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSScroller.h>

@class CALayer;
@class NSColor;
@protocol NSScrollerImpDelegate <NSObject>
@optional
- (void)scrollerImp:(id)imp didChangeValue:(double)value;
@end

@interface NSScrollerImp : NSObject {
@private
    NSScroller *_scroller;
    double _doubleValue;
    double _knobLength;
    id<NSScrollerImpDelegate> _delegate;
    double _trackAlpha;
    double _knobAlpha;
    char *_outstandingRolloverAnimationCancelledPtr;
    struct {
        unsigned int partsUsable:2;
        unsigned int overlayScrollerState:2;
        unsigned int enabledFlag:1;
        unsigned int trackingFlag:1;
        unsigned int knobStyleFlag:2;
        unsigned int shouldDrawRolloverStateFlag:1;
        unsigned int useCoreUILayerContents:1;
        unsigned int userInterfaceLayoutDirectionFlag:1;
        unsigned int invalid:1;
        unsigned int reserved:20;
        unsigned int reserved2:32;
    } _sFlags;
    CALayer *_layer;
    CALayer *_trackLayer;
    double _presentationValue;
    unsigned int _usePresentationValue:1;
    unsigned int _reservedPresentation:31;
    CALayer *_knobLayer;
    NSSize _boundsSize;
    double _knobProportion;
    unsigned int _isHorizontal:1;
    unsigned int _avoidingOtherScrollerThumb:1;
    unsigned int _reservedOrientation:30;
    NSColor *_trackColor;
    NSColor *_knobColor;
}
+ (Class)scrollerImpClassForStyle:(NSScrollerStyle)style controlSize:(unsigned long long)size;
+ (instancetype)scrollerImpWithStyle:(NSScrollerStyle)style controlSize:(unsigned long long)size horizontal:(BOOL)horizontal replacingScrollerImp:(NSScrollerImp *)imp;
+ (double)scrollerWidth;
+ (double)scrollerWidthForControlSize:(unsigned long long)size scrollerStyle:(NSScrollerStyle)style;
@property (nonatomic, weak) id target;
@property (nonatomic) SEL action;
@property (nonatomic, retain) CALayer *layer;
@property (nonatomic, retain) CALayer *trackLayer;
@property (nonatomic, retain) CALayer *knobLayer;
@property (nonatomic, readonly) unsigned long long controlSize;
@property (nonatomic, readonly) NSScrollerStyle scrollerStyle;
@property (nonatomic) NSScrollerKnobStyle knobStyle;
@property (nonatomic, getter=isHorizontal) BOOL horizontal;
@property (nonatomic) long long userInterfaceLayoutDirection;
@property (nonatomic) NSSize boundsSize;
@property (nonatomic, getter=isEnabled) BOOL enabled;
@property (nonatomic, getter=isAvoidingOtherScrollerThumb) BOOL avoidingOtherScrollerThumb;
@property (nonatomic) double doubleValue;
@property (nonatomic) double presentationValue;
@property (nonatomic, getter=shouldUsePresentationValue) BOOL usePresentationValue;
@property (nonatomic) double knobProportion;
@property (nonatomic, readonly) double knobLength;
@property (nonatomic) double uiStateTransitionProgress;
@property (nonatomic) double expansionTransitionProgress;
@property (nonatomic) double trackAlpha;
@property (nonatomic) double knobAlpha;
@property (nonatomic) BOOL shouldDrawRolloverState;
@property (nonatomic, getter=isExpanded) BOOL expanded;
@property (nonatomic, copy) NSColor *trackColor;
@property (nonatomic, copy) NSColor *knobColor;
@property (nonatomic, weak) NSScroller *scroller;
@property (nonatomic, weak) id<NSScrollerImpDelegate> delegate;
@property (nonatomic, getter=isTracking) BOOL tracking;
@property (nonatomic, readonly) double trackBoxWidth;
@property (nonatomic, readonly) double trackWidth;
@property (nonatomic, readonly) double trackSideInset;
@property (nonatomic, readonly) double trackEndInset;
@property (nonatomic, readonly) double knobEndInset;
@property (nonatomic, readonly) double knobMinLength;
@property (nonatomic, readonly) unsigned long long usableParts;
- (BOOL)hitTestForLocalPoint:(NSPoint)point;
- (void)mouseEnteredScroller;
- (void)mouseExitedScroller;
- (void)updateTrackingAreas;
- (void)removeTrackingAreas;
- (void)setExpanded:(BOOL)expanded;
- (void)setOverlayScrollerState:(unsigned long long)state forceImmediately:(BOOL)immediately;
- (void)drawKnob;
- (void)drawKnobWithAlpha:(double)alpha;
- (void)drawKnobSlotInRect:(NSRect)rect highlight:(BOOL)highlight;
- (void)drawKnobSlotInRect:(NSRect)rect highlight:(BOOL)highlight alpha:(double)alpha;
- (NSRect)rectForPart:(NSScrollerPart)part;
- (void)invalidate;
@end
