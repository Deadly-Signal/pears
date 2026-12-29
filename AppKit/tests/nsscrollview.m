// SPDX-License-Identifier: MIT
#import <AppKit/NSScrollView.h>

int main(void)
{
    NSScrollView *scrollView = [[NSScrollView alloc] initWithFrame:NSMakeRect(0, 0, 240, 160)];
    NSView *document = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 480, 320)];
    scrollView.documentView = document;
    scrollView.hasVerticalScroller = YES;
    scrollView.hasHorizontalScroller = YES;
    scrollView.autohidesScrollers = YES;
    scrollView.borderType = NSBezelBorder;
    [scrollView scrollClipView:scrollView.contentView toPoint:NSMakePoint(4, 8)];
    return scrollView.documentView == document &&
           scrollView.hasVerticalScroller && scrollView.hasHorizontalScroller &&
           scrollView.autohidesScrollers && scrollView.borderType == NSBezelBorder &&
           scrollView.documentVisibleRect.size.width == document.bounds.size.width &&
           scrollView.documentVisibleRect.size.height == document.bounds.size.height ? 0 : 1;
}
