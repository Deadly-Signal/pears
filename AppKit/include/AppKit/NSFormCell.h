// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSActionCell.h>

@class NSAttributedString, NSFont;

@interface NSFormCell : NSActionCell {
@private
    double _titleWidth;
    double _titleEndPoint;
    double _preferredTextFieldWidth;
    id _titleCell;
}
- (instancetype)init;
- (instancetype)initTextCell:(NSString *)string;
- (double)titleWidth;
- (void)setTitleWidth:(double)width;
- (NSString *)title;
- (void)setTitle:(NSString *)title;
- (NSAttributedString *)attributedTitle;
- (void)setAttributedTitle:(NSAttributedString *)title;
- (NSFont *)titleFont;
- (void)setTitleFont:(NSFont *)font;
- (double)preferredTextFieldWidth;
- (void)setPreferredTextFieldWidth:(double)width;
- (NSSize)cellSizeForBounds:(NSRect)bounds;
- (NSRect)drawingRectForBounds:(NSRect)bounds;
- (void)drawWithFrame:(NSRect)frame inView:(id)view;
- (void)drawInteriorWithFrame:(NSRect)frame inView:(id)view;
@end
