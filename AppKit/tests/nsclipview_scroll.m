// SPDX-License-Identifier: MIT
#import <AppKit/NSClipView.h>
#import <AppKit/NSScrollView.h>

int main(void)
{
    NSScrollView *scrollView = [[NSScrollView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 100.0, 80.0)];
    NSView *document = [[NSView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 300.0, 240.0)];
    scrollView.documentView = document;
    NSClipView *clipView = scrollView.contentView;
    if (clipView == nil || clipView.documentView != document)
        return 1;

    [clipView scrollToPoint:NSMakePoint(40.0, 30.0)];
    if (clipView.bounds.origin.x != 40.0 ||
        clipView.bounds.origin.y != 30.0)
        return 2;

    NSPoint aligned = [clipView _pixelAlignProposedScrollPosition:
        NSMakePoint(41.25, 32.75)];
    if (aligned.x != 41.25 || aligned.y != 32.75)
        return 3;

    [clipView _setDocumentViewAlignment:1];
    NSPoint constrained = [clipView constrainScrollPoint:NSMakePoint(900.0, 900.0)];
    if (constrained.x != NSMaxX(document.bounds) ||
        constrained.y != NSMaxY(document.bounds))
        return 4;

    clipView.contentInsets = (NSEdgeInsets){4.0, 5.0, 6.0, 7.0};
    NSRect visible = clipView.documentVisibleRect;
    if (visible.size.width != clipView.bounds.size.width - 12.0 ||
        visible.size.height != clipView.bounds.size.height - 10.0)
        return 5;

    [clipView setNeedsDisplay:YES];
    [scrollView reflectScrolledClipView:clipView];
    [clipView _updateOverhangSubviewsIfNeeded];
    [clipView _removeOverhangSubviewsIfNeeded];
    return 0;
}
