// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>
#import <AppKit/NSEvent.h>

#ifndef PEARS_NS_SCROLLER_STYLE_DEFINED
#define PEARS_NS_SCROLLER_STYLE_DEFINED 1
typedef long long NSScrollerStyle;
enum {
    NSScrollerStyleLegacy = 0,
    NSScrollerStyleOverlay = 1
};
#endif

typedef long long NSScrollerKnobStyle;
enum {
    NSScrollerKnobStyleDefault = 0,
    NSScrollerKnobStyleDark = 1,
    NSScrollerKnobStyleLight = 2
};

typedef unsigned long long NSScrollerPart;
enum {
    NSScrollerNoPart = 0,
    NSScrollerIncrementLine = 1,
    NSScrollerDecrementLine = 2,
    NSScrollerIncrementPage = 3,
    NSScrollerDecrementPage = 4,
    NSScrollerKnob = 5,
    NSScrollerKnobSlot = 6
};

typedef unsigned long long NSScrollerArrowPosition;
enum {
    NSScrollerArrowsMaxEnd = 0,
    NSScrollerArrowsMinEnd = 1,
    NSScrollerArrowsNone = 2,
    NSScrollerArrowsDefaultSetting = NSScrollerArrowsMaxEnd
};

typedef unsigned long long NSUsableScrollerParts;
enum {
    NSNoScrollerParts = 0,
    NSOnlyScrollerArrows = 1,
    NSAllScrollerParts = 2
};

@interface NSScroller : NSControl {
@private
    struct {
        unsigned int isHoriz : 1;
        unsigned int arrowsLoc : 2;
        unsigned int partsUsable : 2;
        unsigned int fine : 1;
        unsigned int needsEnableFlush : 1;
        unsigned int thumbing : 1;
        unsigned int slotDrawn : 1;
        unsigned int knobDrawn : 1;
        unsigned int lit : 1;
        unsigned int knobLit : 1;
        unsigned int reserved : 1;
        unsigned int controlTint : 3;
        unsigned int repeatCount : 16;
    } sFlags;
    id _scrollerImp;
    double _curValue;
    double _percent;
    double _knobSize;
    struct {
        unsigned int hitPart : 4;
        unsigned int controlSize : 2;
        unsigned int inMaxEnd : 1;
        unsigned int setFloatValueOverridden : 1;
        unsigned int setFloatValueKnobProportionOverridden : 1;
        unsigned int style : 1;
        unsigned int styleCompatibility : 1;
        unsigned int overlayScrollerState : 2;
        unsigned int knobStyle : 2;
        unsigned int reserved0 : 2;
        unsigned int isTrackingMouse : 1;
        unsigned int reserved1 : 14;
    } _sFlags2;
    signed char __prefersFlushBottomAppearance;
}

+ (double)scrollerWidth;
+ (double)scrollerWidthForControlSize:(unsigned long long)controlSize;
+ (double)scrollerWidthForControlSize:(unsigned long long)controlSize
                         scrollerStyle:(NSScrollerStyle)style;
+ (NSScrollerStyle)preferredScrollerStyle;
- (double)doubleValue;
- (void)setDoubleValue:(double)value;
- (float)floatValue;
- (void)setFloatValue:(float)value;
- (void)setFloatValue:(float)value knobProportion:(double)proportion;
- (double)knobProportion;
- (void)setKnobProportion:(double)proportion;
- (unsigned long long)_overlayScrollerState;
- (double)overlayScrollerKnobAlpha;
- (double)overlayScrollerTrackAlpha;
- (void)setOverlayScrollerKnobAlpha:(double)alpha;
- (void)setOverlayScrollerTrackAlpha:(double)alpha;
- (void)_setOverlayScrollerState:(unsigned long long)state
                 forceImmediately:(BOOL)immediately;
- (double)_thumbingDoubleValue;
- (void)_setThumbingDoubleValue:(double)value;
- (double)_thumbingKnobProportion;
- (void)_setThumbingKnobProportion:(double)proportion;
- (NSScrollerStyle)scrollerStyle;
- (void)setScrollerStyle:(NSScrollerStyle)style;
- (NSScrollerKnobStyle)knobStyle;
- (void)setKnobStyle:(NSScrollerKnobStyle)style;
- (unsigned long long)controlSize;
- (void)setControlSize:(unsigned long long)size;
- (NSScrollerArrowPosition)arrowsPosition;
- (void)setArrowsPosition:(NSScrollerArrowPosition)position;
- (BOOL)isHorizontal;
- (long long)_orientation;
- (NSScrollerPart)_hitPart;
- (void)_setHitPart:(NSScrollerPart)part;
- (signed char)_prefersFlushBottomAppearance;
- (void)set_prefersFlushBottomAppearance:(signed char)appearance;
- (NSUsableScrollerParts)usableParts;
- (NSScrollerPart)hitPart;
- (NSScrollerPart)testPart:(NSPoint)point;
- (NSRect)rectForPart:(NSScrollerPart)part;
- (void)_changeDoubleValueWithActionBy:(double)delta;
- (void)_decrementLine:(id)sender;
- (void)_incrementLine:(id)sender;
- (void)_decrementPage:(id)sender;
- (void)_incrementPage:(id)sender;
- (id)accessibilityValueAttribute;
- (id)accessibilityRoleAttribute;
- (void)accessibilitySetValueAttribute:(id)value;
- (id)accessibilityChildrenAttribute;
- (BOOL)_accessibilityIsSupportedPartCode:(unsigned long long)code;
- (const unsigned long long *)_accessibilitySupportedPartCodes;
- (id)_accessibilityUIElementForPartCode:(unsigned long long)code;
- (void)drawKnob;
- (void)drawParts;
- (void)drawRect:(NSRect)dirtyRect;
- (void)mouseEntered:(NSEvent *)event;
- (void)mouseMoved:(NSEvent *)event;
- (void)mouseExited:(NSEvent *)event;
- (void)mouseDown:(NSEvent *)event;
- (void)mouseDragged:(NSEvent *)event;
- (void)mouseUp:(NSEvent *)event;
- (void)keyDown:(NSEvent *)event;
@end
