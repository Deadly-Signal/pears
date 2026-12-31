// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>

@class NSTextFieldCell;
@class NSMutableArray;
@interface NSNextStepFrame : NSView {
@private
    NSTextFieldCell *titleCell;
    NSMutableArray *edgeResizingTrackingAreas;
    id nsfReserved;
    unsigned long long styleMask;
    struct { unsigned int defeatTitleWrap:1; unsigned int resizeByIncrement:1; unsigned int RESERVED:30; } fvFlags;
    NSSize sizingParams;
}
@property unsigned long long styleMask;
+ (NSRect)contentRectForFrameRect:(NSRect)rect styleMask:(unsigned long long)mask;
+ (NSRect)frameRectForContentRect:(NSRect)rect styleMask:(unsigned long long)mask;
- (NSRect)contentRect;
- (NSRect)titlebarRect;
- (void)tile;
@end
