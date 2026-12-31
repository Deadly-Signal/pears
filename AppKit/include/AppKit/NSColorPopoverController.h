// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSViewController.h>
#import <AppKit/NSColor.h>

@class NSColorWell, NSPopover, NSButton;

@interface NSColorPopoverController : NSViewController {
@private
    id _topBarMatrixView;
    id _colorMatrixView;
    NSButton *_colorPanelButton;
    NSPopover *_popover;
    __weak NSColorWell *_delegate;
    id _colorPanelButtonBottomConstraint;
}
@property (nonatomic, retain) NSPopover *popover;
@property (nonatomic, assign) NSColorWell *delegate;
@property (nonatomic) BOOL showsColorPanelButton;
- (void)matrixColorPicker:(id)picker selectedColor:(NSColor *)color;
@end
