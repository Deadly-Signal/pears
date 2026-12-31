// SPDX-License-Identifier: MIT
#import <AppKit/NSViewHost.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSViewHostingTraits.h>
#import <objc/runtime.h>
static char PearsViewHostViewKey, PearsViewHostTraitsKey;
@implementation NSViewHost
- (instancetype)initWithView:(NSView *)view traits:(NSViewHostingTraits *)traits delegate:(id)delegate {
    if ((self = [super init])) { _delegate = delegate; objc_setAssociatedObject(self, &PearsViewHostViewKey, view, OBJC_ASSOCIATION_RETAIN_NONATOMIC); self.hostingTraits = traits ?: [[NSViewHostingTraits alloc] init]; }
    return self;
}
- (id)layerHost { return _layerHost; }
- (NSViewHostingTraits *)hostingTraits { return objc_getAssociatedObject(self, &PearsViewHostTraitsKey); }
- (void)setHostingTraits:(NSViewHostingTraits *)value { objc_setAssociatedObject(self, &PearsViewHostTraitsKey, [value copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSSize)intrinsicContentSize { NSView *view = objc_getAssociatedObject(self, &PearsViewHostViewKey); return view ? view.intrinsicContentSize : NSZeroSize; }
- (NSEdgeInsets)alignmentRectInsets { return (NSEdgeInsets){0.0, 0.0, 0.0, 0.0}; }
- (NSResponder *)firstResponder { NSView *view = objc_getAssociatedObject(self, &PearsViewHostViewKey); return view.window.firstResponder; }
- (signed char)handleEvent:(id)event { (void)event; // TODO: Route events through the hosted-view context.
    return 0;
}
- (signed char)makeFirstResponder:(NSResponder *)responder { NSView *view = objc_getAssociatedObject(self, &PearsViewHostViewKey); return [view.window makeFirstResponder:responder]; }
- (void)sendEvents:(id)events { (void)events; /* TODO: Forward event batches to the host connection. */ }
- (void)update { }
- (void)viewHostingContextNeedsUpdate:(id)update { (void)update; [self update]; }
@end
