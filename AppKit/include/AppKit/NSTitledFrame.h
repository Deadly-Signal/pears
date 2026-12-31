// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSFrameView.h>

@class NSDocumentDragButton;
@interface NSTitledFrame : NSFrameView {
@private
    long long resizeFlags;
    NSDocumentDragButton *fileButton;
    NSSize titleCellSize;
}
- (NSDocumentDragButton *)fileButton;
- (NSRect)titlebarRect;
- (NSRect)contentRect;
- (void)tile;
@end
