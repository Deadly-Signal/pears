// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@class NSArray;
typedef struct CGImage *CGImageRef;

@interface NSTextPreview : NSObject {
@protected
    CGImageRef _previewImage;
    NSArray *_candidateRects;
    NSRect _presentationFrame;
}
@property (nonatomic) CGImageRef previewImage;
@property (nonatomic) NSRect presentationFrame;
@property (nonatomic, retain) NSArray *candidateRects;
- (instancetype)initWithSnapshotImage:(CGImageRef)image presentationFrame:(NSRect)frame;
- (instancetype)initWithSnapshotImage:(CGImageRef)image presentationFrame:(NSRect)frame
                        candidateRects:(NSArray *)rects;
@end
