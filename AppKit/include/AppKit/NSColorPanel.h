// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSPanel.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSArray.h>

@class NSColorList;

FOUNDATION_EXPORT NSString * const NSColorPanelColorDidChangeNotification;

typedef enum NSColorPanelModeValue {
    NSColorPanelModeNone = -1,
    NSColorPanelModeGray = 0,
    NSColorPanelModeRGB = 1,
    NSColorPanelModeCMYK = 2,
    NSColorPanelModeHSB = 3,
    NSColorPanelModeCustomPalette = 4,
    NSColorPanelModeColorList = 5,
    NSColorPanelModeWheel = 6,
    NSColorPanelModeCrayon = 7,
} NSColorPanelModeValue;

// Tahoe NSColorPanel extends NSPanel's 520-byte instance with the ivars
// listed in the local Tahoe 25G229 Objective-C metadata. Keep declared storage
// in that order; picker state and UI storage stay out of line or use these slots.
@interface NSColorPanel : NSPanel {
@private
    id _colorSwatch;
    id _accessoryContainerView;
    id _colorWell;
    id _magnifyButton;
    id _middleView;
    id _opacitySlider;
    id _opacityText;
    id _opacityView;
    id _modalButtons;
    id _pickerView;
    id _gainSlider;
    id _gainText;
    id _gainView;
    id _pickersWithLoadedViews;
    id _customViewsList;
    id _customPickerList;
    id _currViewObject;
    id _accessoryView;
    SEL _action;
    NSSize _minColorPanelSize;
    NSSize _maxColorPanelSize;
    id _accessoryContainerViewHeight;
    id _opacityTextFieldBottom;
    id _opacityTextFieldTop;
    id _gainViewHeight;
    unsigned long _colorSettingSuppressionCount;
    signed char _handlingOpacityMoveAction;
    signed char _handlingGainMoveAction;
    signed char _ignoreConstraints;
    signed char _continuous;
    signed char _stillInitializing;
    signed char _hasModalAppearance;
    id _opacityTextController;
    id _gainTextController;
    id _observedWindow;
    id _observedAppearanceTarget;
    signed char _showsAlpha;
    double _maximumLinearExposure;
    signed char _gainEnabled;
    id _activeColorSpace;
    id _target;
    // Tahoe instance size is 824 bytes (including NSObject header).
}
+ (NSColorPanel *)sharedColorPanel;
+ (BOOL)sharedColorPanelExists;
+ (void)setPickerMode:(NSInteger)mode;
+ (void)setPickerMask:(unsigned long)mask;
+ (BOOL)loadsExternalColorPickers;
+ (void)setLoadsExternalColorPickers:(BOOL)loads;
+ (void)warmupExternalColorPickersIfNecessary;
+ (void)registerColorPicker:(Class)pickerClass;
+ (void)unregisterColorPicker:(Class)pickerClass;
+ (NSArray *)registeredColorPickers;
+ (id)colorPickerForMode:(NSInteger)mode;
@property (nonatomic, copy) NSColor *color;
// NSColorPanelModeNone is reported when colorMask has no enabled picker.
@property (nonatomic) NSInteger mode;
@property (nonatomic) BOOL showsAlpha;
@property (nonatomic, getter=isContinuous) BOOL continuous;
@property (nonatomic, readonly) double alpha;
@property (nonatomic) id target;
@property (nonatomic) SEL action;
@property (nonatomic, retain) NSView *accessoryView;
@property (nonatomic, readonly) long long colorMask;
@property (nonatomic) double maximumLinearExposure;
- (id)setColorMask:(long long)mask;
- (void)attachColorList:(NSColorList *)colorList;
- (void)detachColorList:(NSColorList *)colorList;
@end
