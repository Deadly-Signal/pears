// SPDX-License-Identifier: MIT
#import <AppKit/NSViewHost.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSViewHostingTraits.h>
#import <objc/runtime.h>
#import <objc/message.h>

@implementation NSViewHost
- (instancetype)initWithView:(NSView *)view traits:(NSViewHostingTraits *)traits delegate:(id)delegate {
    if ((self = [super init])) {
        _delegate = delegate;
        Class contextClass = NSClassFromString(@"NSViewLayerHostingContext");
        SEL initializer = sel_registerName("initWithContentView:traits:delegate:");
        if (contextClass && [contextClass instancesRespondToSelector:initializer]) {
            id allocatedContext = ((id (*)(id, SEL))objc_msgSend)(contextClass, sel_registerName("alloc"));
            _context = ((id (*)(id, SEL, id, id, id))objc_msgSend)(
                allocatedContext, initializer, view,
                traits ?: [[NSViewHostingTraits alloc] init], self);
            Class layerHostClass = NSClassFromString(@"CALayerHost");
            if (layerHostClass) {
                _layerHost = ((id (*)(id, SEL))objc_msgSend)(
                    ((id (*)(id, SEL))objc_msgSend)(layerHostClass, sel_registerName("alloc")),
                    sel_registerName("init"));
            }
        }
        self.hostingTraits = traits;
    }
    return self;
}
- (id)layerHost { return _layerHost; }
- (NSViewHostingTraits *)hostingTraits { return ((id (*)(id, SEL))objc_msgSend)(_context, sel_registerName("hostingTraits")); }
- (void)setHostingTraits:(NSViewHostingTraits *)value {
    if (!_context) return;
    ((void (*)(id, SEL, id))objc_msgSend)(_context, sel_registerName("setHostingTraits:"), [value copy]);
    [self update];
}
- (NSSize)intrinsicContentSize {
    return _context ? ((NSSize (*)(id, SEL))objc_msgSend)(_context, sel_registerName("intrinsicContentSize")) : NSZeroSize;
}
- (NSEdgeInsets)alignmentRectInsets { return (NSEdgeInsets){0.0, 0.0, 0.0, 0.0}; }
- (NSResponder *)firstResponder {
    return _context ? ((id (*)(id, SEL))objc_msgSend)(_context, sel_registerName("firstResponder")) : nil;
}
- (signed char)handleEvent:(id)event {
    if (!_context || !event) return 0;
    return ((signed char (*)(id, SEL, id))objc_msgSend)(_context, sel_registerName("handleEvent:"), event);
}
- (signed char)makeFirstResponder:(NSResponder *)responder {
    if (!_context) return 0;
    return ((signed char (*)(id, SEL, id))objc_msgSend)(_context, sel_registerName("makeFirstResponder:"), responder);
}
- (void)sendEvents:(id)events {
    if (_context && events) {
        ((void (*)(id, SEL, id))objc_msgSend)(_context, sel_registerName("sendEvents:"), events);
    }
}
- (void)update {
    if (!_context) return;
    ((void (*)(id, SEL))objc_msgSend)(_context, sel_registerName("update"));
    if (_layerHost && [_context respondsToSelector:sel_registerName("contextId")]) {
        unsigned int contextID = ((unsigned int (*)(id, SEL))objc_msgSend)(
            _context, sel_registerName("contextId"));
        ((void (*)(id, SEL, unsigned int))objc_msgSend)(
            _layerHost, sel_registerName("setContextId:"), contextID);
    }
}
- (void)viewHostingContextNeedsUpdate:(id)update {
    (void)update;
    [self update];
}
@end
