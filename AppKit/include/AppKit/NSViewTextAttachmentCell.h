// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSTokenAttachment.h>
#import <AppKit/NSView.h>

@class NSLayoutManager, NSTextContainer;

@interface NSViewTextAttachmentCell : NSTextAttachmentCell
- (Class)textAttachmentViewProviderClass;
- (void)_helperDeallocatedForView:(NSView *)view layoutManager:(NSLayoutManager *)manager;
- (void)_textAttachmentCellBaseDrawWithFrame:(NSRect)frame inView:(NSView *)view characterIndex:(NSUInteger)index layoutManager:(NSLayoutManager *)manager;
- (void)addView:(NSView *)attachmentView frame:(NSRect)frame toView:(NSView *)view characterIndex:(NSUInteger)index layoutManager:(NSLayoutManager *)manager;
- (void)adjustView:(NSView *)attachmentView frame:(NSRect)frame forView:(NSView *)view characterIndex:(NSUInteger)index layoutManager:(NSLayoutManager *)manager;
- (void)drawWithFrame:(NSRect)frame inView:(NSView *)view characterIndex:(NSUInteger)index layoutManager:(NSLayoutManager *)manager;
- (id)helperForView:(NSView *)view layoutManager:(NSLayoutManager *)manager characterIndex:(NSUInteger)index;
- (void)releaseView:(NSView *)view;
- (void)removeView:(NSView *)attachmentView fromView:(NSView *)view layoutManager:(NSLayoutManager *)manager;
- (BOOL)usesTextAttachmentView;
- (NSView *)viewForCharacterIndex:(NSUInteger)index layoutManager:(NSLayoutManager *)manager;
- (NSView *)viewWithFrame:(NSRect)frame forView:(NSView *)view characterIndex:(NSUInteger)index layoutManager:(NSLayoutManager *)manager;
- (BOOL)wantsToTrackMouse;
@end

@interface NSViewTextAttachmentCellHelper : NSObject {
@protected
    NSView *_view;
    NSViewTextAttachmentCell *_attachmentCell;
    NSLayoutManager *_layoutManager;
}
- (instancetype)initWithView:(NSView *)view layoutManager:(NSLayoutManager *)manager characterIndex:(NSUInteger)index attachmentCell:(NSViewTextAttachmentCell *)cell;
- (NSView *)view;
- (void)setView:(NSView *)view;
- (void)removeView;
@end

@interface NSImageKitViewTextAttachmentCell : NSViewTextAttachmentCell
- (Class)_imageKitViewClass;
- (void)_loadImageKit;
- (NSRect)cellFrameForTextContainer:(NSTextContainer *)container proposedLineFragment:(NSRect)fragment glyphPosition:(NSPoint)position characterIndex:(NSUInteger)index;
@end

@interface NSImageKitViewTextAttachmentCellHelper : NSViewTextAttachmentCellHelper {
@protected
    NSUInteger _charIndex;
}
- (NSUInteger)characterIndex;
- (void)setCharacterIndex:(NSUInteger)index;
- (void)viewFrameChanged:(NSView *)changed;
@end

@interface NSImageViewTextAttachmentCell : NSViewTextAttachmentCell
@end

@interface NSMovieViewTextAttachmentCell : NSViewTextAttachmentCell
- (instancetype)initWithMovie:(id)movie;
@end

@interface NSMultiplePagePDFImageViewTextAttachmentCell : NSViewTextAttachmentCell {
@protected
    signed char _isExpanded;
}
- (NSRect)cellFrameForTextContainer:(NSTextContainer *)container proposedLineFragment:(NSRect)fragment glyphPosition:(NSPoint)position characterIndex:(NSUInteger)index;
- (NSSize)cellSize;
@end
