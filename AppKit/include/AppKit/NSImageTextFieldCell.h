// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSTextFieldCell.h>

@class NSImage, NSImageCell;

@interface NSImageTextFieldCell : NSTextFieldCell {
@private
    NSImageCell *_imageCell;
    unsigned int _rowSizeStyle : 3;
    unsigned int _outlineCellFrameSet : 1;
    unsigned int _reservedFlags : 28;
}
- (instancetype)init;
- (NSImage *)image;
- (void)setImage:(NSImage *)image;
- (NSInteger)rowSizeStyle;
- (void)setRowSizeStyle:(NSInteger)style;
- (double)imageSize;
- (NSRect)imageRectForBounds:(NSRect)bounds;
- (void)drawWithFrame:(NSRect)frame inView:(id)view;
- (void)drawInteriorWithFrame:(NSRect)frame inView:(id)view;
@end
