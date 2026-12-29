// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <Foundation/NSString.h>

typedef unsigned long long NSBoxType;
typedef unsigned long long NSBorderType;
typedef unsigned long long NSTitlePosition;

@interface NSBox : NSView
- (instancetype)initWithFrame:(NSRect)frame;
@property (nonatomic) NSBoxType boxType;
@property (nonatomic) NSBorderType borderType;
@property (nonatomic) NSTitlePosition titlePosition;
@property (nonatomic, copy) NSString *title;
@property (nonatomic) double borderWidth;
@property (nonatomic) double cornerRadius;
@property (nonatomic, getter=isTransparent) BOOL transparent;
@end
