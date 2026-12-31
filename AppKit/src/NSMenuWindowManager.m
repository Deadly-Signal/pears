// SPDX-License-Identifier: MIT

#import <AppKit/NSMenuWindowManager.h>
#import <objc/runtime.h>

static char NSMenuWindowManagerSharedKey;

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
    (void)windowID;
    return [self sharedMenuWindowManager];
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
- (unsigned int)windowID { return 0; }
- (void)orderFront {}
- (void)orderOut {}
- (void)invalidate {}
- (void)flush {}
// TODO: Connect to the native menu window/backing-store lifecycle; this
// fallback preserves the measured object layout but does not present windows.
@end
