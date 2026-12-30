// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@interface NSColor : NSObject <NSCopying>
+ (instancetype)colorWithCalibratedRed:(double)red
                                  green:(double)green
                                   blue:(double)blue
                                  alpha:(double)alpha;
+ (instancetype)colorWithCalibratedWhite:(double)white alpha:(double)alpha;
+ (instancetype)blackColor;
+ (instancetype)whiteColor;
+ (instancetype)grayColor;
+ (instancetype)darkGrayColor;
+ (instancetype)lightGrayColor;
+ (instancetype)redColor;
+ (instancetype)greenColor;
+ (instancetype)blueColor;
+ (instancetype)clearColor;
+ (instancetype)controlTextColor;
+ (instancetype)disabledControlTextColor;
+ (instancetype)selectedControlColor;
+ (instancetype)selectedControlTextColor;
+ (instancetype)controlBackgroundColor;
+ (instancetype)windowBackgroundColor;
+ (instancetype)textColor;
+ (instancetype)textBackgroundColor;
+ (instancetype)contentBackgroundColor;
@property (nonatomic, readonly) double redComponent;
@property (nonatomic, readonly) double greenComponent;
@property (nonatomic, readonly) double blueComponent;
@property (nonatomic, readonly) double alphaComponent;
- (void)set;
- (void)setFill;
- (void)setStroke;
@end

void NSRectFill(NSRect rect);
void NSFrameRect(NSRect rect);
