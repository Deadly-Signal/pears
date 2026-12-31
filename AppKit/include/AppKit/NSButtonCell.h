// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSActionCell.h>
#import <AppKit/NSButton.h>

@class NSSound;

@interface NSButtonCell : NSActionCell {
@private
    unsigned short _periodicDelay;
    unsigned short _periodicInterval;
    NSString *_altContents;
    id _sound;
    NSString *_keyEquivalent;
    struct {
        unsigned int _legacyBezelStyle : 3;
        unsigned int showsBorderOnlyWhileMouseInside : 1;
        unsigned int mouseInside : 1;
        unsigned int _legacyBezelStyle2 : 1;
        unsigned int imageScaling : 2;
        unsigned int keyEquivalentModifierMask : 24;
    } _bcFlags2;
    struct {
        unsigned int __reserved : 1;
        unsigned int calculatingPreferredAppearance : 1;
        unsigned int alwaysRadioExclusive : 1;
        unsigned int leadingOrTrailing : 1;
        unsigned int __reserved3 : 1;
        unsigned int imageHugsTitle : 1;
        unsigned int __reserved2 : 1;
        unsigned int isDrawingFocus : 1;
        unsigned int useButtonImageSource : 1;
        unsigned int hasTitleTextField : 1;
        unsigned int isDrawingDisclosure : 1;
        unsigned int suppressAXValueChangeNote : 1;
        unsigned int doesNotDimImage : 1;
        unsigned int inset : 2;
        unsigned int transparent : 1;
        unsigned int inIntermediateDisclosure : 1;
        unsigned int __reserved4 : 2;
        unsigned int imageAndText : 1;
        unsigned int bottomOrLeft : 1;
        unsigned int horizontal : 1;
        unsigned int imageOverlaps : 1;
        unsigned int bordered : 1;
        unsigned int drawing : 1;
        unsigned int lightByGray : 1;
        unsigned int lightByBackground : 1;
        unsigned int lightByContents : 1;
        unsigned int changeGray : 1;
        unsigned int changeBackground : 1;
        unsigned int changeContents : 1;
        unsigned int pushIn : 1;
    } _bcFlags;
    NSImage *_normalImage;
    id _alternateImageOrKeyEquivalentFont;
    unsigned long long _bezelStyle;
    unsigned long long _buttonType;
    long long _resolvedButtonStyle;
    id _buttonCellAuxStorage;
    id _symbolConfiguration;
    id _visualProvider;
    unsigned int _usesContentView : 1;
    unsigned int _inFunctionRow : 1;
    unsigned int _inMetricsAppearance : 1;
    unsigned int _subclassWantsTemplateStylingSPI : 1;
    unsigned int _controlViewIsButton : 1;
    unsigned int _visualProviderNeedsRefresh : 1;
}

- (instancetype)initTextCell:(NSString *)string;
- (instancetype)initImageCell:(NSImage *)image;
- (NSButtonType)buttonType;
- (void)setButtonType:(NSButtonType)type;
- (NSBezelStyle)bezelStyle;
- (void)setBezelStyle:(NSBezelStyle)style;
- (NSString *)alternateTitle;
- (void)setAlternateTitle:(NSString *)title;
- (NSAttributedString *)attributedAlternateTitle;
- (void)setAttributedAlternateTitle:(NSAttributedString *)title;
- (NSImage *)alternateImage;
- (void)setAlternateImage:(NSImage *)image;
- (NSString *)keyEquivalent;
- (void)setKeyEquivalent:(NSString *)key;
- (NSUInteger)keyEquivalentModifierMask;
- (void)setKeyEquivalentModifierMask:(NSUInteger)mask;
- (NSUInteger)imagePosition;
- (void)setImagePosition:(NSUInteger)position;
- (NSUInteger)imageScaling;
- (void)setImageScaling:(NSUInteger)scaling;
- (NSUInteger)controlSize;
- (void)setControlSize:(NSUInteger)size;
- (BOOL)isTransparent;
- (void)setTransparent:(BOOL)transparent;
- (BOOL)showsBorderOnlyWhileMouseInside;
- (void)setShowsBorderOnlyWhileMouseInside:(BOOL)shows;
- (NSSound *)sound;
- (void)setSound:(NSSound *)sound;
- (void)setPeriodicDelay:(float)delay interval:(float)interval;
- (void)getPeriodicDelay:(float *)delay interval:(float *)interval;
- (void)setNextState;
- (BOOL)startTrackingAt:(NSPoint)point inView:(id)view;
- (void)stopTracking:(NSPoint)lastPoint at:(NSPoint)point
               inView:(id)view mouseIsUp:(BOOL)mouseIsUp;
- (void)performClick:(id)sender;
@end
