// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <Foundation/NSString.h>
#import <AppKit/NSColor.h>

@class NSCell, NSFont;

typedef unsigned long long NSBoxType;
typedef unsigned long long NSBorderType;
typedef unsigned long long NSTitlePosition;

@interface NSBox : NSView
- (instancetype)initWithFrame:(NSRect)frame;
@property (nonatomic) NSBoxType boxType;
@property (nonatomic) NSBorderType borderType;
@property (nonatomic) NSTitlePosition titlePosition;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, retain) NSFont *titleFont;
@property (nonatomic, readonly) NSCell *titleCell;
@property (nonatomic, readonly) NSRect borderRect;
@property (nonatomic, readonly) NSRect titleRect;
@property (nonatomic, copy) NSColor *borderColor;
@property (nonatomic, copy) NSColor *fillColor;
@property (nonatomic) double borderWidth;
@property (nonatomic) double cornerRadius;
@property (nonatomic, getter=isTransparent) BOOL transparent;
@end
