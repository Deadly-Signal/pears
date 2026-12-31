// SPDX-License-Identifier: MIT
#import <AppKit/NSStatusItemHostingView.h>
#import <AppKit/NSSceneHostingController.h>
#import <objc/runtime.h>
@implementation NSStatusItemHostingView
- (id)initWithScene:(id)scene {
    if ((self = [super initWithFrame:NSZeroRect])) _scene = scene;
    return self;
}
- (id)scene { return _scene; }
- (id)delegate { return _delegate; }
- (void)setDelegate:(id)value { _delegate = value; }
- (NSRect)offScreenPositioningFrame { return _offScreenPositioningFrame; }
- (void)setOffScreenPositioningFrame:(NSRect)value {
    _offScreenPositioningFrame = value;
    [self setNeedsLayout:YES];
}
- (signed char)disableEvents { return _disableEvents; }
- (void)setDisableEvents:(signed char)value { _disableEvents = value != 0; }
- (void)setItemViewHostingController:(NSSceneHostingController *)controller {
    _hostingController = controller;
}
- (void)activate { [_hostingController activate]; }
- (void)invalidate {
    [_hostingController invalidate];
    _hostingController = nil;
    _scene = nil;
}
- (void)dealloc { [self invalidate]; }
@end
