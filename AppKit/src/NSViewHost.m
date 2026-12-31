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
- (NSViewHostingTraits *)hostingTraits
{
    SEL selector = sel_registerName("hostingTraits");
    return [_context respondsToSelector:selector]
        ? ((id (*)(id, SEL))objc_msgSend)(_context, selector) : nil;
}
- (void)setHostingTraits:(NSViewHostingTraits *)value {
    SEL selector = sel_registerName("setHostingTraits:");
    if (![_context respondsToSelector:selector]) return;
    ((void (*)(id, SEL, id))objc_msgSend)(_context, selector, [value copy]);
    [self update];
}
- (NSSize)intrinsicContentSize {
    SEL selector = sel_registerName("intrinsicContentSize");
    return [_context respondsToSelector:selector]
        ? ((NSSize (*)(id, SEL))objc_msgSend)(_context, selector) : NSZeroSize;
}
- (NSEdgeInsets)alignmentRectInsets { return (NSEdgeInsets){0.0, 0.0, 0.0, 0.0}; }
- (NSResponder *)firstResponder {
    SEL selector = sel_registerName("firstResponder");
    return [_context respondsToSelector:selector]
        ? ((id (*)(id, SEL))objc_msgSend)(_context, selector) : nil;
}
- (signed char)handleEvent:(id)event {
    SEL selector = sel_registerName("handleEvent:");
    if (!event || ![_context respondsToSelector:selector]) return 0;
    return ((signed char (*)(id, SEL, id))objc_msgSend)(_context, selector, event);
}
- (signed char)makeFirstResponder:(NSResponder *)responder {
    SEL selector = sel_registerName("makeFirstResponder:");
    if (![_context respondsToSelector:selector]) return 0;
    return ((signed char (*)(id, SEL, id))objc_msgSend)(_context, selector, responder);
}
- (void)sendEvents:(id)events {
    SEL selector = sel_registerName("sendEvents:");
    if (events && [_context respondsToSelector:selector]) {
        ((void (*)(id, SEL, id))objc_msgSend)(_context, selector, events);
    }
}
- (void)update {
    SEL updateSelector = sel_registerName("update");
    if ([_context respondsToSelector:updateSelector]) {
        ((void (*)(id, SEL))objc_msgSend)(_context, updateSelector);
    }
    SEL contextIDSelector = sel_registerName("contextId");
    SEL setContextIDSelector = sel_registerName("setContextId:");
    if (_layerHost && [_context respondsToSelector:contextIDSelector] &&
        [_layerHost respondsToSelector:setContextIDSelector]) {
        unsigned int contextID = ((unsigned int (*)(id, SEL))objc_msgSend)(
            _context, contextIDSelector);
        ((void (*)(id, SEL, unsigned int))objc_msgSend)(
            _layerHost, setContextIDSelector, contextID);
    }
}
- (void)viewHostingContextNeedsUpdate:(id)update {
    (void)update;
    [self update];
}
@end
