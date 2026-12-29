// SPDX-License-Identifier: MIT
#import <AppKit/NSClipView.h>

int main(void)
{
    NSClipView *clip = [[NSClipView alloc] initWithFrame:NSMakeRect(0, 0, 100, 80)];
    NSView *document = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 300, 200)];
    clip.documentView = document;
    clip.contentInsets = (NSEdgeInsets){ 4, 5, 6, 7 };
    [clip scrollToPoint:NSMakePoint(500, 500)];
    NSRect visible = clip.documentVisibleRect;
    return clip.documentView == document &&
           clip.documentRect.size.width == 300 &&
           clip.contentInsets.left == 5 &&
           visible.origin.x == 205 && visible.origin.y == 126 ? 0 : 1;
}
