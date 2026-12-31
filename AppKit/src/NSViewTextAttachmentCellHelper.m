// SPDX-License-Identifier: MIT
#import <AppKit/NSViewTextAttachmentCell.h>

@implementation NSViewTextAttachmentCellHelper
- (instancetype)initWithView:(NSView *)view layoutManager:(NSLayoutManager *)manager characterIndex:(NSUInteger)index attachmentCell:(NSViewTextAttachmentCell *)cell
{
    (void)index;
    self = [super init];
    if (self != nil) {
        _view = view;
        _layoutManager = manager;
        _attachmentCell = cell;
    }
    return self;
}
- (void)dealloc
{
    [self removeView];
}
- (NSView *)view { return _view; }
- (void)setView:(NSView *)view { _view = view; }
- (void)removeView
{
    NSView *view = _view;
    _view = nil;
    if (view != nil && [view superview] != nil)
        [view removeFromSuperview];
}
@end

@implementation NSImageKitViewTextAttachmentCellHelper
- (NSUInteger)characterIndex { return _charIndex; }
- (void)setCharacterIndex:(NSUInteger)index { _charIndex = index; }
- (void)viewFrameChanged:(NSView *)changed
{
    (void)changed;
}
@end
