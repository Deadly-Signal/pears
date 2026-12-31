// SPDX-License-Identifier: MIT
#import <AppKit/NSBrowserScrollView.h>
#import <AppKit/NSBrowser.h>
@implementation _NSBrowserScrollView
- (NSBrowser *)_enclosingBrowserView {
    for (NSView *view = self; view != nil; view = view.superview)
        if ([view isKindOfClass:NSClassFromString(@"NSBrowser")]) return (NSBrowser *)view;
    return nil;
}
- (NSEdgeInsets)_automaticContentInsets { return NSEdgeInsetsZero; }
- (NSEdgeInsets)contentInsets { return NSEdgeInsetsZero; }
- (BOOL)hasScrolledContentsUnderTitlebar { return NO; }
- (BOOL)preservesContentDuringLiveResize { return YES; }
- (void)scrollWheel:(NSEvent *)event { [super scrollWheel:event]; }
- (void)setScrollerStyle:(NSScrollerStyle)style { [super setScrollerStyle:style]; }
- (void)tile { [super tile]; }
- (instancetype)initWithFrame:(NSRect)frame { return [super initWithFrame:frame]; }
@end
