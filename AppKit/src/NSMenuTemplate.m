// SPDX-License-Identifier: MIT

#import <AppKit/NSMenuTemplate.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSEvent.h>
#import <objc/runtime.h>

static char NSMenuTemplateMenuKey;
static char NSMenuTemplateOwnerKey;

@implementation NSMenuTemplate
- (instancetype)initWithMenu:(NSMenu *)menu {
    self = [super init];
    if (self != nil) {
        objc_setAssociatedObject(self, &NSMenuTemplateMenuKey, menu,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        title = [menu.title copy] ?: @"";
    }
    return self;
}
- (NSString *)title { return title; }
- (void)setTitle:(NSString *)value {
    title = [value copy] ?: @"";
    self.menu.title = title;
}
- (NSMenu *)menu { return objc_getAssociatedObject(self, &NSMenuTemplateMenuKey); }
- (void)setMenu:(NSMenu *)menu {
    objc_setAssociatedObject(self, &NSMenuTemplateMenuKey, menu,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    title = [menu.title copy] ?: @"";
}
- (id)owner { return objc_getAssociatedObject(self, &NSMenuTemplateOwnerKey); }
- (void)setOwner:(id)value {
    objc_setAssociatedObject(self, &NSMenuTemplateOwnerKey, value,
                             OBJC_ASSOCIATION_ASSIGN);
}
- (NSInteger)numberOfItems { return self.menu.numberOfItems; }
- (void)popUpWithEvent:(NSEvent *)event {
    [self.menu popUpContextMenuWithEvent:event forView:view];
}
@end
