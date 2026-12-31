// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>
@class NSImage, NSMenu, NSSegmentedControl;

@interface NSComboButton : NSControl {
@private
    long long _style;
    NSMenu *_comboButtonMenu;
    NSString *_title;
    NSImage *_image;
    unsigned long long _imageScaling;
    NSSegmentedControl *_segmentedControl;
}
+ (instancetype)comboButtonWithTitle:(NSString *)title menu:(NSMenu *)menu
                               target:(id)target action:(SEL)action;
+ (instancetype)comboButtonWithTitle:(NSString *)title image:(NSImage *)image
                                menu:(NSMenu *)menu target:(id)target action:(SEL)action;
+ (instancetype)comboButtonWithImage:(NSImage *)image menu:(NSMenu *)menu
                               target:(id)target action:(SEL)action;
- (instancetype)initWithFrame:(NSRect)frame;
@property (copy) NSString *title;
@property (strong) NSImage *image;
@property unsigned long long imageScaling;
@property (strong) NSMenu *menu;
@property long long style;
@property NSUInteger controlSize;
- (void)drawRect:(NSRect)dirtyRect;
@end
