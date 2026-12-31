// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSViewController.h>
#import <Foundation/NSArray.h>
@class NSColor, NSColorList;
@protocol NSTouchBarColorPickerViewControllerDelegate <NSObject>
@optional
- (void)touchBarColorPickerViewController:(id)controller didPickColor:(NSColor *)color;
@end
@interface NSTouchBarColorPickerViewController : NSViewController {
    long long _currentMode; NSColor *_currentColor;
    __weak id<NSTouchBarColorPickerViewControllerDelegate> _delegate;
    NSColorList *_colorList; NSArray *_allowedColorSpaces;
    signed char _allowsAlpha, _supportsPressAndHoldVariants;
}
@property (weak) id<NSTouchBarColorPickerViewControllerDelegate> delegate;
@property (copy) NSColor *currentColor;
@property signed char allowsAlpha;
@property (copy) NSArray *allowedColorSpaces;
@property long long currentMode;
@property (retain) NSColorList *colorList;
@property signed char colorListSupportsPressAndHoldVariants;
@property (readonly, copy) NSColor *workingColor;
- (instancetype)initWithInitialColor:(NSColor *)color;
- (NSView *)_currentPreferredPickerView;
- (void)_pickColor:(NSColor *)color;
@end
