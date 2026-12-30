// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSCell.h>

@class NSImage;
@class NSEvent;

@interface NSBrowserCell : NSCell {
@private
    signed char _branchImageEnabled;
}

@property (getter=isLeaf) signed char leaf;
@property (getter=isLoaded) signed char loaded;
@property (retain) NSImage *alternateImage;

- (instancetype)initTextCell:(NSString *)string;
- (instancetype)initImageCell:(NSImage *)image;
+ (void)initialize;
+ (NSImage *)branchImage;
+ (NSImage *)highlightedBranchImage;
- (void)setImage:(NSImage *)image;
- (NSImage *)image;
- (void)setAlternateImage:(NSImage *)image;
- (NSImage *)alternateImage;
- (void)reset;
- (void)set;
- (signed char)isLoaded;
- (signed char)isLeaf;
- (void)setLeaf:(signed char)leaf;
- (void)setLoaded:(signed char)loaded;
- (struct CGRect)imageRectForBounds:(struct CGRect)bounds;
- (struct CGSize)_branchImageReservedSize;
- (struct CGRect)_branchImageReservedRectForBounds:(struct CGRect)bounds
                                            inView:(id)view;
- (struct CGRect)_branchImageRectForBounds:(struct CGRect)bounds
                                    inView:(id)view;
- (struct CGRect)_titleReservedRectForBounds:(struct CGRect)bounds;
- (struct CGRect)_imageReservedRectForBounds:(struct CGRect)bounds;
- (struct CGRect)_browserCell_imageRectForBounds:(struct CGRect)bounds;
- (NSUInteger)hitTestForEvent:(NSEvent *)event
                       inRect:(struct CGRect)rect
                       ofView:(id)view;
@end
