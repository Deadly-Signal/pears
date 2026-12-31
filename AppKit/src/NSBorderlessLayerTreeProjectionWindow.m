// SPDX-License-Identifier: MIT
#import <AppKit/NSBorderlessLayerTreeProjectionWindow.h>
#import <AppKit/NSView.h>
#import <objc/message.h>
#import <objc/runtime.h>
@implementation _NSBorderlessLayerTreeProjectionWindow
- (instancetype)initWithContentRect:(NSRect)rect
{
    self = [super initWithContentRect:rect styleMask:0 backing:NSBackingStoreBuffered defer:NO];
    if (self) {
        SEL opaque = NSSelectorFromString(@"setOpaque:");
        SEL background = NSSelectorFromString(@"setBackgroundColor:");
        SEL shadow = NSSelectorFromString(@"setHasShadow:");
        SEL ignoresMouse = NSSelectorFromString(@"setIgnoresMouseEvents:");
        if ([self respondsToSelector:opaque])
            ((void (*)(id, SEL, BOOL))objc_msgSend)(self, opaque, NO);
        if ([self respondsToSelector:background])
            ((void (*)(id, SEL, id))objc_msgSend)(self, background, nil);
        if ([self respondsToSelector:shadow])
            ((void (*)(id, SEL, BOOL))objc_msgSend)(self, shadow, NO);
        if ([self respondsToSelector:ignoresMouse])
            ((void (*)(id, SEL, BOOL))objc_msgSend)(self, ignoresMouse, YES);
        SEL wantsLayer = NSSelectorFromString(@"setWantsLayer:");
        if ([self.contentView respondsToSelector:wantsLayer])
            ((void (*)(id, SEL, BOOL))objc_msgSend)(self.contentView, wantsLayer, YES);
    }
    return self;
}
- (CALayer *)rootLayer { return self.contentView.layer; }
- (BOOL)_ignoredForScripting { return YES; }
- (void)orderWindow:(NSInteger)window relativeTo:(NSInteger)other
{
    SEL selector = NSSelectorFromString(@"orderWindow:relativeTo:");
    struct objc_super receiver = { self, class_getSuperclass(object_getClass(self)) };
    ((void (*)(struct objc_super *, SEL, NSInteger, NSInteger))objc_msgSendSuper)(
        &receiver, selector, window, other);
}
@end
