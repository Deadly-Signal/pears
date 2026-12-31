// SPDX-License-Identifier: MIT
#import <AppKit/NSStatusItemAuxiliaryHostingView.h>
#import <AppKit/NSSceneHostingController.h>
@implementation NSStatusItemAuxiliaryHostingView
- (id)_initWithHostingController:(NSSceneHostingController *)controller statusItemHost:(NSStatusItemHost *)host name:(NSString *)name {
    if ((self = [super initWithFrame:NSZeroRect])) {
        _controller = controller;
        _statusItemHost = host;
        _name = [name copy];
    }
    return self;
}
- (NSSceneHostingController *)controller { return _controller; }
- (NSStatusItemHost *)statusItemHost { return _statusItemHost; }
- (void)activate { [_controller activate]; }
- (void)invalidate { [_controller invalidate]; _controller = nil; _statusItemHost = nil; }
- (void)didInvalidateSceneHostingController:(NSSceneHostingController *)controller {
    if (_controller == controller) _controller = nil;
}
- (void)dealloc { [self invalidate]; }
@end
