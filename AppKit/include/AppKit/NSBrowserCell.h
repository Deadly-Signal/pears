// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSCell.h>

@class NSImage;

@interface NSBrowserCell : NSCell {
@private
    signed char _branchImageEnabled;
}

@property (getter=isLeaf) signed char leaf;
@property (getter=isLoaded) signed char loaded;
@property (retain) NSImage *image;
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
@end
