// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>

@class NSColor;
@class NSImage;
@class NSTrackingArea;
@class NSPopover;
@protocol NSColorWellVisualProvider;

// Tahoe 26 layout: instance size 688 bytes; subclass ivars begin at 0x258.
// Keep these fields in schema-9 order; behavioral state uses the native slots.
@interface NSColorWell : NSControl {
@private
    NSColor *_color;
    struct __cwFlags {
        unsigned int isActive : 1;
        unsigned int isBordered : 1;
        unsigned int isNotContinuous : 1;
        unsigned int refusesFR : 1;
    } _cwFlags;
    NSImage *_image;
    NSObject<NSColorWellVisualProvider> *_visualProvider;
    unsigned int _hasDrawRectOverride : 1;
    unsigned int _hasDrawWellOverride : 1;
    signed char _mouseInside;
    signed char _orderColorPanelOnActivate;
    signed char _showsMixedState;
    signed char _supportsAlpha;
    long long _colorWellStyle;
    id _pulldownTarget;
    SEL _pulldownAction;
    NSTrackingArea *_pulldownTrackingArea;
    NSPopover *_presentedPopover;
    double _maxGain;
}

- (instancetype)initWithFrame:(NSRect)frame;
+ (instancetype)colorWellWithStyle:(long long)style;
@property (nonatomic, copy) NSColor *color;
@property (nonatomic, readonly, getter=isActive) BOOL active;
@property (nonatomic, getter=isBordered) BOOL bordered;
@property (nonatomic) long long colorWellStyle;
@property (nonatomic, strong) NSImage *image;
@property (nonatomic, getter=isContinuous) BOOL continuous;
@property (nonatomic) signed char supportsAlpha;
@property (nonatomic) signed char showsMixedState;
@property (nonatomic) signed char orderColorPanelOnActivate;
- (void)takeColorFrom:(id)sender;
- (void)activate:(BOOL)activate;
- (void)deactivate;
- (void)acceptColor:(NSColor *)color atPoint:(NSPoint)point;
- (unsigned long long)draggingEntered:(id)draggingInfo;
- (BOOL)performDragOperation:(id)draggingInfo;
@end
