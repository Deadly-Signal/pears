// SPDX-License-Identifier: MIT
#import <AppKit/NSViewTextAttachmentCell.h>

@implementation NSViewTextAttachmentCell
- (Class)textAttachmentViewProviderClass { return Nil; }
- (void)_helperDeallocatedForView:(NSView *)view layoutManager:(NSLayoutManager *)manager
{
    (void)view;
    (void)manager;
}
- (void)_textAttachmentCellBaseDrawWithFrame:(NSRect)frame inView:(NSView *)view characterIndex:(NSUInteger)index layoutManager:(NSLayoutManager *)manager
{
    (void)frame;
    (void)view;
    (void)index;
    (void)manager;
}
- (void)addView:(NSView *)attachmentView frame:(NSRect)frame toView:(NSView *)view characterIndex:(NSUInteger)index layoutManager:(NSLayoutManager *)manager
{
    (void)index;
    (void)manager;
    if (attachmentView != nil && attachmentView != view) {
        [attachmentView setFrame:frame];
        [view addSubview:attachmentView];
    }
}
- (void)adjustView:(NSView *)attachmentView frame:(NSRect)frame forView:(NSView *)view characterIndex:(NSUInteger)index layoutManager:(NSLayoutManager *)manager
{
    (void)view;
    (void)index;
    (void)manager;
    [attachmentView setFrame:frame];
}
- (void)drawWithFrame:(NSRect)frame inView:(NSView *)view characterIndex:(NSUInteger)index layoutManager:(NSLayoutManager *)manager
{
    (void)frame;
    (void)view;
    (void)index;
    (void)manager;
}
- (id)helperForView:(NSView *)view layoutManager:(NSLayoutManager *)manager characterIndex:(NSUInteger)index
{
    return [[NSViewTextAttachmentCellHelper alloc] initWithView:view layoutManager:manager characterIndex:index attachmentCell:self];
}
- (void)releaseView:(NSView *)view { (void)view; }
- (void)removeView:(NSView *)attachmentView fromView:(NSView *)view layoutManager:(NSLayoutManager *)manager
{
    (void)view;
    (void)manager;
    if ([attachmentView superview] != nil)
        [attachmentView removeFromSuperview];
}
- (BOOL)usesTextAttachmentView { return YES; }
- (NSView *)viewForCharacterIndex:(NSUInteger)index layoutManager:(NSLayoutManager *)manager
{
    (void)index;
    (void)manager;
    return nil;
}
- (NSView *)viewWithFrame:(NSRect)frame forView:(NSView *)view characterIndex:(NSUInteger)index layoutManager:(NSLayoutManager *)manager
{
    (void)frame;
    (void)view;
    (void)index;
    (void)manager;
    return nil;
}
- (BOOL)wantsToTrackMouse { return NO; }
@end

