// SPDX-License-Identifier: MIT
#import <AppKit/NSClipView.h>
#import <math.h>

int main(void)
{
    NSClipView *clip = [[NSClipView alloc] initWithFrame:NSMakeRect(0, 0, 100, 80)];
    NSView *document = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 300, 200)];
    clip.documentView = document;
    clip.contentInsets = (NSEdgeInsets){ 4, 5, 6, 7 };
    [clip scrollToPoint:NSMakePoint(500, 500)];
    NSRect visible = clip.documentVisibleRect;
    if (clip.documentView != document || clip.documentRect.size.width != 300 ||
        clip.contentInsets.left != 5 || visible.origin.x != 205 ||
        visible.origin.y != 126 || visible.size.width != 88 ||
        visible.size.height != 70)
        return 1;

    clip.contentSize = NSMakeSize(320, 180);
    [clip scrollToPoint:NSMakePoint(500, 500)];
    NSPoint origin = clip.bounds.origin;
    [clip scrollToPoint:NSMakePoint(NAN, INFINITY)];
    return origin.x == 220 && origin.y == 100 &&
           clip.bounds.origin.x == origin.x && clip.bounds.origin.y == origin.y ? 0 : 2;
}
