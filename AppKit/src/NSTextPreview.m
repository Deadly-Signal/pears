// SPDX-License-Identifier: MIT
#import <AppKit/NSTextPreview.h>
#import <CoreGraphics/CGImage.h>
#import <Foundation/NSArray.h>

@implementation NSTextPreview
// TODO: Bridge to WTTextPreview only after its private ABI and ownership
// contract are verified; retain the public snapshot value implementation until then.
- (instancetype)initWithSnapshotImage:(CGImageRef)image presentationFrame:(NSRect)frame
{
    return [self initWithSnapshotImage:image presentationFrame:frame candidateRects:nil];
}
- (instancetype)initWithSnapshotImage:(CGImageRef)image presentationFrame:(NSRect)frame
                        candidateRects:(NSArray *)rects
{
    self = [super init];
    if (self) { self.previewImage = image; _presentationFrame = frame; self.candidateRects = rects; }
    return self;
}
- (CGImageRef)previewImage { return _previewImage; }
- (void)setPreviewImage:(CGImageRef)value { if (_previewImage != value) { if (_previewImage) CGImageRelease(_previewImage); _previewImage = value ? CGImageRetain(value) : NULL; } }
- (NSRect)presentationFrame { return _presentationFrame; }
- (void)setPresentationFrame:(NSRect)value { _presentationFrame = value; }
- (NSArray *)candidateRects { return _candidateRects; }
- (void)setCandidateRects:(NSArray *)value { if (_candidateRects != value) { _candidateRects = [value copy]; } }
- (void)dealloc
{
    if (_previewImage != NULL)
        CGImageRelease(_previewImage);
}
@end
