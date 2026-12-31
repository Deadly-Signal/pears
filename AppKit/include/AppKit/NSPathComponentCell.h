// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSTextFieldCell.h>
#import <Foundation/NSURL.h>

@class NSImage;
@class NSView;

// Tahoe 25G229 x86-64 instance storage follows NSTextFieldCell at 0xf8.
@interface NSPathComponentCell : NSTextFieldCell {
@private
    NSImage *_componentImage;
    double _minWidth;
    double _fullWidth;
    struct {
        unsigned int shouldDrawArrow : 1;
        unsigned int drawsAsNavigationBar : 1;
        unsigned int isFirstItem : 1;
        unsigned int isLastItem : 1;
        unsigned int isDropTarget : 1;
        unsigned int reserved : 27;
    } _flags;
    NSImage *_originalImage;
    NSURL *_url;
    double _resizedWidth;
    double _currentWidth;
}

+ (NSSize)_iconSizeForControlSize:(unsigned long long)size;
- (instancetype)initTextCell:(NSString *)string;
- (instancetype)initImageCell:(NSImage *)image;
@property (nonatomic, retain) NSImage *image;
@property (nonatomic, copy) NSURL *URL;
- (double)_minWidth;
- (double)_fullWidth;
- (double)_resizedWidth;
- (void)_setResizedWidth:(double)width;
- (double)_currentWidth;
- (void)_setCurrentWidth:(double)width;
- (BOOL)_drawsAsNavigationBar;
- (void)_setDrawsAsNavigationBar:(BOOL)value;
- (BOOL)_isFirstItem;
- (void)_setIsFirstItem:(BOOL)value;
- (BOOL)_isLastItem;
- (void)_setIsLastItem:(BOOL)value;
- (BOOL)_isDropTarget;
- (void)_setIsDropTarget:(BOOL)value;
- (BOOL)_shouldDrawArrow;
- (void)_setShouldDrawArrow:(BOOL)value;
- (void)_setShouldDrawArrowYes;
- (NSSize)_iconSize;
- (NSSize)cellSizeForBounds:(NSRect)bounds;
- (NSRect)imageRectForBounds:(NSRect)bounds;
- (NSRect)titleRectForBounds:(NSRect)bounds;
- (NSRect)titleRectForBounds:(NSRect)bounds imageRect:(NSRect)imageRect;
- (void)drawWithFrame:(NSRect)frame inView:(NSView *)view;
- (void)drawInteriorWithFrame:(NSRect)frame inView:(NSView *)view;
@end
