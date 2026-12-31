// SPDX-License-Identifier: MIT
#import <AppKit/NSCandidateBarCompositeCandidate.h>
#import <Foundation/NSString.h>

@implementation NSCandidateBarCompositeCandidate
- (instancetype)initWithImage:(NSImage *)image attributedString:(NSAttributedString *)string {
    return [self initWithImage:image attributedString:string spacing:0.0];
}
- (instancetype)initWithImage:(NSImage *)image attributedString:(NSAttributedString *)string spacing:(double)spacing {
    return [self initWithImage:image attributedString:string spacing:spacing isSimpleCandidate:NO isEmojiCandidate:NO];
}
- (instancetype)initWithImage:(NSImage *)image attributedString:(NSAttributedString *)string spacing:(double)spacing isSimpleCandidate:(BOOL)simple isEmojiCandidate:(BOOL)emoji {
    if ((self = [super init])) {
        _image = [image copy]; _attributedString = [string copy]; _spacing = MAX(0.0, spacing);
        _flags = (unsigned char)((simple ? 1U : 0U) | (emoji ? 2U : 0U));
    }
    return self;
}
- (NSImage *)image { return _image; }
- (NSAttributedString *)attributedString { return _attributedString; }
- (double)spacing { return _spacing; }
- (NSString *)string { return _attributedString.string ?: @""; }
- (BOOL)hasContent { return _image != nil || _attributedString.length != 0; }
- (BOOL)isSimpleCandidate { return (_flags & 1U) != 0; }
- (BOOL)isEmojiCandidate { return (_flags & 2U) != 0; }
- (id)copyWithZone:(NSZone *)zone {
    return [[[self class] allocWithZone:zone] initWithImage:_image attributedString:_attributedString spacing:_spacing isSimpleCandidate:self.isSimpleCandidate isEmojiCandidate:self.isEmojiCandidate];
}
- (NSString *)description { return [NSString stringWithFormat:@"<%@: image=%@ string=%@ spacing=%.2f>", NSStringFromClass(self.class), _image, self.string, _spacing]; }
@end
