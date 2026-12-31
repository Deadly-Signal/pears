// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <AppKit/NSImageView.h>
#import <AppKit/NSTextField.h>
#import <Foundation/NSArray.h>

@class NSTintConfiguration;

// Tahoe x86-64 table cell storage. The four flags share the 0x250 word.
@interface NSTableCellView : NSView {
@private
    id _autounbinder;
    NSTextField *_textField;
    NSImageView *_imageView;
    id _objectValue;
    NSTintConfiguration *_tintConfiguration;
    long long _rowSizeStyle;
    long long _backgroundStyle;
    struct {
        unsigned int doingLayout : 1;
        unsigned int isGroupRow : 1;
        unsigned int isSourceList : 1;
        unsigned int followsKeyState : 1;
    } _cellFlags;
}

- (instancetype)initWithFrame:(NSRect)frame;
@property (nonatomic, retain) id objectValue;
@property (nonatomic, retain) NSTextField *textField;
@property (nonatomic, retain) NSImageView *imageView;
@property (nonatomic) long long backgroundStyle;
@property (nonatomic) long long rowSizeStyle;
@property (nonatomic, readonly, copy) NSArray *draggingImageComponents;
@property (nonatomic, retain) NSTintConfiguration *tintConfiguration;
- (void)layout;
- (void)viewDidChangeEffectiveAppearance;
- (NSTextField *)_textFieldForStyling;
- (void)_updateViewsForTintConfiguration;
- (signed char)wantsUpdateLayer;
- (void)updateLayer;
- (void)_setIsGroupRow:(signed char)isGroupRow
           isSourceList:(signed char)isSourceList
         followsKeyState:(signed char)followsKeyState;
@end
