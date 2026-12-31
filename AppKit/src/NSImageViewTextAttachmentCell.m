// SPDX-License-Identifier: MIT
#import <AppKit/NSViewTextAttachmentCell.h>
#import <AppKit/NSImageView.h>

@implementation NSImageViewTextAttachmentCell
- (NSView *)viewWithFrame:(NSRect)frame forView:(NSView *)view characterIndex:(NSUInteger)index layoutManager:(NSLayoutManager *)manager
{
    (void)view;
    (void)index;
    (void)manager;
    NSImageView *imageView = [[NSImageView alloc] initWithFrame:frame];
    NSTextAttachmentCell *attachment = _attachment;
    id image = [attachment respondsToSelector:@selector(image)] ? [attachment performSelector:@selector(image)] : nil;
    if ([imageView respondsToSelector:@selector(setImage:)])
        [imageView performSelector:@selector(setImage:) withObject:image];
    return imageView;
}
- (void)addView:(NSView *)attachmentView frame:(NSRect)frame toView:(NSView *)view characterIndex:(NSUInteger)index layoutManager:(NSLayoutManager *)manager
{
    [super addView:attachmentView frame:frame toView:view characterIndex:index layoutManager:manager];
}
@end
