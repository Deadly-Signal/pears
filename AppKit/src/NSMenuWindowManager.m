// SPDX-License-Identifier: MIT

#import <AppKit/NSMenuWindowManager.h>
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
- (void)setFrame:(NSRect)value { _frame = value; }
- (NSRect)menuItemsClipRect { return _menuItemsClipRect; }
- (void)setMenuItemsClipRect:(NSRect)value { _menuItemsClipRect = value; }
- (NSRect)selectionMaterialRect { return _selectionMaterialRect; }
- (void)setSelectionMaterialRect:(NSRect)value { _selectionMaterialRect = value; }
- (unsigned int)windowID {
    NSNumber *value = objc_getAssociatedObject(self,
                                               &NSMenuWindowManagerWindowIDKey);
    return value != nil ? value.unsignedIntValue : 0;
}
- (void)orderFront {}
- (void)orderOut {}
- (void)invalidate {}
- (void)flush {}
// TODO: Implement orderFront/orderOut/invalidate/flush using the WindowServer
// menu-window lifecycle and backing-store APIs when those interfaces are exposed.
@end
