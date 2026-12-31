// SPDX-License-Identifier: MIT
#import <AppKit/NSScrollView.h>
#import <AppKit/NSBrowserColumnsContainerView.h>
#import <objc/runtime.h>

@interface NSView (PearsBrowserScrolling)
- (void)scrollPoint:(NSPoint)point;
- (BOOL)scrollRectToVisible:(NSRect)rect;
- (void)scrollRect:(NSRect)rect by:(NSSize)delta;
@end

@implementation _NSBrowserColumnsContainerView
- (BOOL)_ignoringScrolling { return _brccvFlags.ignoreScrolling != 0; }
- (void)_setIgnoringScrolling:(BOOL)value { _brccvFlags.ignoreScrolling = value ? 1U : 0U; }
- (NSSize)_minimumFrameSize {
    NSRect bounds = self.bounds;
    for (NSView *view in self.subviews) {
        NSRect frame = view.frame;
        bounds.size.width = MAX(bounds.size.width, NSMaxX(frame));
        bounds.size.height = MAX(bounds.size.height, NSMaxY(frame));
    }
    return bounds.size;
}
- (NSBrowser *)_enclosingBrowserView {
    for (NSView *view = self; view != nil; view = view.superview)
        if ([view isKindOfClass:NSClassFromString(@"NSBrowser")]) return (NSBrowser *)view;
    return nil;
}
- (void)setFrameOrigin:(NSPoint)origin {
    if (!_brccvFlags.ignoreScrolling) [super setFrameOrigin:origin];
}
- (void)setFrameSize:(NSSize)size {
    [super setFrameSize:NSMakeSize(MAX(0.0, size.width), MAX(0.0, size.height))];
}
- (BOOL)isOpaque { return NO; }
- (BOOL)preservesContentDuringLiveResize { return YES; }
- (BOOL)wantsUpdateLayer { return YES; }
- (void)updateLayer {}
- (NSView *)hitTest:(NSPoint)point {
    NSView *hit = [super hitTest:point];
    return hit == self ? nil : hit;
}
- (void)scrollPoint:(NSPoint)point {
    if (!_brccvFlags.ignoreScrolling) [super scrollRectToVisible:NSMakeRect(point.x, point.y, 1.0, 1.0)];
}
- (BOOL)scrollRectToVisible:(NSRect)rect {
    return !_brccvFlags.ignoreScrolling && [super scrollRectToVisible:rect];
}
- (void)scrollRect:(NSRect)rect by:(NSSize)delta {
    if (!_brccvFlags.ignoreScrolling) [super scrollRect:rect by:delta];
}
- (void)drawRect:(NSRect)rect { (void)rect; }
// Drawing is intentionally transparent until the browser owns a theme/focus
// ring provider; the container must not paint over column content.
@end
