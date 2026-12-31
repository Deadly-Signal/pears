// SPDX-License-Identifier: MIT
#import <AppKit/NSView.h>
@class NSBrowser;

@interface _NSBrowserColumnsContainerView : NSView {
@private
    struct { unsigned int ignoreScrolling:1; unsigned int reserved:31; } _brccvFlags;
}
- (BOOL)_ignoringScrolling;
- (void)_setIgnoringScrolling:(BOOL)scrolling;
- (NSSize)_minimumFrameSize;
- (NSBrowser *)_enclosingBrowserView;
@end
