// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <Foundation/NSString.h>
#import <AppKit/NSColor.h>

@class NSCell, NSFont;
@protocol NSBoxVisualProvider;

typedef unsigned long long NSBoxType;
typedef unsigned long long NSBorderType;
typedef unsigned long long NSTitlePosition;

enum {
    NSBoxPrimary = 0,
    NSBoxSecondary = 1,
    NSBoxSeparator = 2,
    NSBoxOldStyle = 3,
    NSBoxCustom = 4
};

@interface NSBox : NSView {
@private
    NSSize _offsets;
    id _aux;
    signed char _masksContentView;
    id<NSBoxVisualProvider> _visualProvider;
    NSView *_contentView;
    NSRect _borderRect;
    id _titleCell;
    NSRect _titleRect;
    struct __bFlags {
        unsigned long long borderType:2;
        unsigned long long titlePosition:3;
        unsigned long long backgroundTransparent:1;
        unsigned long long orientation:2;
        unsigned long long needsTile:1;
        unsigned long long transparent:1;
        unsigned long long boxType:3;
        unsigned long long useSuperAddSubview:1;
        unsigned long long _RESERVED:18;
    } _bFlags;
}
- (instancetype)initWithFrame:(NSRect)frame;
@property (nonatomic) NSBoxType boxType;
@property (nonatomic) NSBorderType borderType;
@property (nonatomic) NSTitlePosition titlePosition;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, retain) NSFont *titleFont;
@property (nonatomic, readonly) NSCell *titleCell;
@property (nonatomic, readonly) NSRect borderRect;
@property (nonatomic, readonly) NSRect titleRect;
@property (nonatomic) NSSize contentViewMargins;
@property (nonatomic, retain) NSView *contentView;
@property (nonatomic, copy) NSColor *borderColor;
@property (nonatomic, copy) NSColor *fillColor;
@property (nonatomic) double borderWidth;
@property (nonatomic) double cornerRadius;
- (void)layout;
- (void)setTitleWithMnemonic:(NSString *)title;
@property (nonatomic, getter=isTransparent) BOOL transparent;
@end
