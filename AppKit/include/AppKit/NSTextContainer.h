// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSGeometry.h>

@class NSLayoutManager, NSTextView;

NS_ASSUME_NONNULL_BEGIN
@interface NSTextContainer : NSObject {
    NSSize _containerSize;
    CGFloat _lineFragmentPadding;
    signed char _tcFlags;
    NSTextView *_textView;
    NSLayoutManager *_layoutManager;
    NSArray *_exclusionPaths;
    NSUInteger _maximumNumberOfLines;
}

- (instancetype)initWithSize:(NSSize)size;
@property (nonatomic) NSSize size;
@property (nonatomic) NSSize containerSize;
@property (nonatomic) CGFloat lineFragmentPadding;
@property (nonatomic) BOOL widthTracksTextView;
@property (nonatomic) BOOL heightTracksTextView;
@property (nonatomic, weak, nullable) NSTextView *textView;
@property (nonatomic, weak, nullable) NSLayoutManager *layoutManager;
@property (nonatomic, copy) NSArray *exclusionPaths;
@property (nonatomic) NSUInteger maximumNumberOfLines;
- (NSRect)lineFragmentRectForProposedRect:(NSRect)proposedRect
                                  atIndex:(NSUInteger)characterIndex
                         writingDirection:(NSInteger)baseWritingDirection
                              remainingRect:(nullable NSRectPointer)remainingRect;
- (NSRect)lineFragmentRectForProposedRect:(NSRect)proposedRect
                                  atIndex:(NSUInteger)characterIndex
                         writingDirection:(NSInteger)baseWritingDirection
                           remainingRect:(nullable NSRectPointer)remainingRect;
- (NSRect)lineFragmentRectForProposedRect:(NSRect)proposedRect
                                  atIndex:(NSUInteger)characterIndex
                                userFlags:(nullable BOOL *)flags;
@end
NS_ASSUME_NONNULL_END
