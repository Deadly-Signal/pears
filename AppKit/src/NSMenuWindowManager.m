// SPDX-License-Identifier: MIT

#import <AppKit/NSMenuWindowManager.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSView.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSMutableDictionary.h>

static char NSMenuWindowManagerSharedKey;
static char NSMenuWindowManagerRegistryKey;
static char NSMenuWindowManagerWindowIDKey;

@implementation NSMenuWindowManager
+ (instancetype)sharedMenuWindowManager {
    NSMenuWindowManager *manager = objc_getAssociatedObject(self, &NSMenuWindowManagerSharedKey);
    if (manager == nil) {
        manager = [[self alloc] init];
        objc_setAssociatedObject(self, &NSMenuWindowManagerSharedKey, manager,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return manager;
}
+ (instancetype)managerForWindowID:(unsigned int)windowID {
    @synchronized (self) {
        NSMutableDictionary *registry =
            objc_getAssociatedObject(self, &NSMenuWindowManagerRegistryKey);
        if (registry == nil) {
            registry = [NSMutableDictionary dictionary];
            objc_setAssociatedObject(self, &NSMenuWindowManagerRegistryKey,
                                     registry, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        NSNumber *key = [NSNumber numberWithUnsignedInt:windowID];
        NSMenuWindowManager *manager = [registry objectForKey:key];
        if (manager == nil) {
            manager = [[self alloc] init];
            objc_setAssociatedObject(manager, &NSMenuWindowManagerWindowIDKey,
                                     key, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            [registry setObject:manager forKey:key];
        }
        return manager;
    }
}
- (instancetype)init {
    self = [super init];
    if (self != nil) {
        _backingStoreScale = 1.0;
        _frame = NSZeroRect;
    }
    return self;
}
- (NSRect)frame { return _frame; }
- (void)setFrame:(NSRect)value
{
    _frame = value;
    id window = _window;
    if ([window respondsToSelector:@selector(setFrame:display:)])
        ((void (*)(id, SEL, NSRect, BOOL))objc_msgSend)(
            window, @selector(setFrame:display:), value, YES);
}
- (NSRect)menuItemsClipRect { return _menuItemsClipRect; }
- (void)setMenuItemsClipRect:(NSRect)value { _menuItemsClipRect = value; }
- (NSRect)selectionMaterialRect { return _selectionMaterialRect; }
- (void)setSelectionMaterialRect:(NSRect)value { _selectionMaterialRect = value; }
- (unsigned int)windowID {
    NSNumber *value = objc_getAssociatedObject(self,
                                               &NSMenuWindowManagerWindowIDKey);
    return value != nil ? value.unsignedIntValue : 0;
}
- (void)orderFront
{
    NSWindow *window = _window;
    if (window == nil) {
        NSRect frame = _frame;
        if (frame.size.width <= 0.0 || frame.size.height <= 0.0)
            return;
        window = [[NSWindow alloc] initWithContentRect:frame styleMask:0
            backing:2 defer:NO];
        if (window == nil)
            return;
        NSView *content = [[NSView alloc] initWithFrame:
            NSMakeRect(0.0, 0.0, frame.size.width, frame.size.height)];
        window.contentView = content;
        _window = window;
    }
    [window orderFront:nil];
}
- (void)orderOut
{
    id window = _window;
    if ([window respondsToSelector:@selector(orderOut:)])
        ((void (*)(id, SEL, id))objc_msgSend)(window, @selector(orderOut:), nil);
}
- (void)invalidate
{
    id window = _window;
    id content = [window respondsToSelector:@selector(contentView)] ?
        ((id (*)(id, SEL))objc_msgSend)(window, @selector(contentView)) : nil;
    if ([content respondsToSelector:@selector(setNeedsDisplay:)])
        ((void (*)(id, SEL, BOOL))objc_msgSend)(
            content, @selector(setNeedsDisplay:), YES);
}
- (void)flush
{
    id window = _window;
    if ([window respondsToSelector:@selector(displayIfNeeded)])
        ((void (*)(id, SEL))objc_msgSend)(window, @selector(displayIfNeeded));
}
@end
