// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSCell.h>

@class NSColor, NSImageSymbolConfiguration, NSTintConfiguration;
@class NSCoder;

@interface NSImageCell : NSCell <NSCopying, NSCoding> {
@private
    struct _NSImageCellAnimationState *_animationState;
    struct {
        unsigned int reserved : 18;
        unsigned int symbolScale : 3;
        unsigned int animates : 1;
        unsigned int alignment : 4;
        unsigned int scaling : 3;
        unsigned int frameStyle : 3;
    } _icFlags;
    NSFont *_symbolFont;
    NSImageSymbolConfiguration *_symbolConfiguration;
    NSImage *_specializedImage;
    NSColor *_contentTintColor;
    NSTintConfiguration *_sidebarTintConfiguration;
    id _scaledImage;
}
- (instancetype)initImageCell:(NSImage *)image;
- (NSImage *)image;
- (void)setImage:(NSImage *)image;
- (unsigned long long)imageAlignment;
- (void)setImageAlignment:(unsigned long long)alignment;
- (unsigned long long)imageScaling;
- (void)setImageScaling:(unsigned long long)scaling;
- (unsigned long long)imageFrameStyle;
- (void)setImageFrameStyle:(unsigned long long)style;
- (signed char)animates;
- (void)setAnimates:(signed char)animates;
- (NSImageSymbolConfiguration *)symbolConfiguration;
- (void)setSymbolConfiguration:(NSImageSymbolConfiguration *)configuration;
- (NSColor *)contentTintColor;
- (void)setContentTintColor:(NSColor *)color;
- (NSString *)accessibilityDescription;
- (void)encodeWithCoder:(NSCoder *)coder;
- (instancetype)initWithCoder:(NSCoder *)coder;
- (NSSize)cellSize;
- (NSSize)cellSizeForBounds:(NSRect)bounds;
- (NSRect)imageRectForBounds:(NSRect)bounds;
- (void)drawWithFrame:(NSRect)frame inView:(id)view;
- (void)drawInteriorWithFrame:(NSRect)frame inView:(id)view;
@end
