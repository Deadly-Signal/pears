// SPDX-License-Identifier: MIT
#import <AppKit/NSViewTextAttachmentCell.h>

@implementation NSImageKitViewTextAttachmentCell
- (Class)_imageKitViewClass { return [NSView class]; }
- (void)_loadImageKit { }
- (NSRect)cellFrameForTextContainer:(NSTextContainer *)container proposedLineFragment:(NSRect)fragment glyphPosition:(NSPoint)position characterIndex:(NSUInteger)index
{
    (void)container;
    (void)position;
    (void)index;
    return fragment;
}
- (id)viewWithFrame:(NSRect)frame forView:(NSView *)view characterIndex:(NSUInteger)index layoutManager:(NSLayoutManager *)manager
{
    (void)view;
    (void)index;
    (void)manager;
    return [[NSView alloc] initWithFrame:frame];
}
- (void)addView:(NSView *)attachmentView frame:(NSRect)frame toView:(NSView *)view characterIndex:(NSUInteger)index layoutManager:(NSLayoutManager *)manager
{
    NSImageKitViewTextAttachmentCellHelper *helper = (id)[self helperForView:attachmentView layoutManager:manager characterIndex:index];
    [helper setCharacterIndex:index];
    [super addView:attachmentView frame:frame toView:view characterIndex:index layoutManager:manager];
}
- (void)adjustView:(NSView *)attachmentView frame:(NSRect)frame forView:(NSView *)view characterIndex:(NSUInteger)index layoutManager:(NSLayoutManager *)manager
{
    (void)view;
    (void)index;
    (void)manager;
    [attachmentView setFrame:frame];
}
@end
