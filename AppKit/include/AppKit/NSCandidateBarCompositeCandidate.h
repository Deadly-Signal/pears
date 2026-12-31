// SPDX-License-Identifier: MIT
#import <Foundation/NSObject.h>
#import <Foundation/NSAttributedString.h>
#import <AppKit/NSImage.h>
@interface NSCandidateBarCompositeCandidate : NSObject <NSCopying> {
@private
    NSImage *_image;
    NSAttributedString *_attributedString;
    double _spacing;
    unsigned char _flags;
}
@property (readonly, copy) NSImage *image;
@property (readonly, copy) NSAttributedString *attributedString;
@property (readonly) double spacing;
- (instancetype)initWithImage:(NSImage *)image attributedString:(NSAttributedString *)string;
- (instancetype)initWithImage:(NSImage *)image attributedString:(NSAttributedString *)string spacing:(double)spacing;
- (instancetype)initWithImage:(NSImage *)image attributedString:(NSAttributedString *)string spacing:(double)spacing isSimpleCandidate:(BOOL)simple isEmojiCandidate:(BOOL)emoji;
- (NSString *)string;
- (BOOL)hasContent;
- (BOOL)isSimpleCandidate;
- (BOOL)isEmojiCandidate;
@end
