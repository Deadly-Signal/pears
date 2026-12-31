// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSArray.h>

@class NSColorPanel, NSColorList, NSImage, NSString;

@interface NSColorPicker : NSObject {
@private
    id _imageObject;
    NSString *_buttonToolTip;
    NSColorPanel *_colorPanel;
}
@property (nonatomic, readonly) NSColorPanel *colorPanel;
@property (nonatomic, readonly) NSImage *provideNewButtonImage;
@property (nonatomic, readonly, copy) NSString *buttonToolTip;
- (instancetype)initWithPickerMask:(unsigned long long)mask colorPanel:(NSColorPanel *)panel;
- (NSSize)minContentSize;
- (NSView *)provideNewView:(BOOL)initialViewRequest;
- (void)attachColorList:(NSColorList *)colorList;
- (void)detachColorList:(NSColorList *)colorList;
- (void)setMode:(NSInteger)mode;
- (NSInteger)currentMode;
- (double)_insertionOrder;
- (NSString *)_buttonToolTip;
- (NSString *)_buttonImageToolTip;
- (void)_setButtonToolTip:(NSString *)toolTip;
- (void)viewSizeChanged:(id)sender;
- (void)alphaControlAddedOrRemoved:(id)sender;
@end

@interface NSColorPickerSliders : NSColorPicker {
@private
    id sliderModePopUp;
    NSView *_slidersView;
    id _greySliders;
    id _rgbSliders;
    id _hsbSliders;
    id _cmykSliders;
    id currViewObject;
    id sliderContainer;
    id colorProfileButton;
    long long modeMask;
}
@property (nonatomic, retain) NSView *slidersView;
- (NSColor *)color;
- (void)setColor:(NSColor *)color;
- (void)forceSetMode:(NSInteger)mode;
- (BOOL)supportsMode:(NSInteger)mode;
@end
