// SPDX-License-Identifier: MIT
#import <AppKit/NSToolbarExtras.h>
#import <AppKit/NSApplication.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char PearsToolbarViewerItemKey;
static char PearsToolbarViewerToolbarViewKey;
static char PearsToolbarViewerVisibilityKey;

@implementation NSToolbarItemViewer
// TODO: Implement full label-stack, overflow, gesture, and badge presentation.
- (instancetype)initWithItem:(NSToolbarItem *)item forToolbarView:(NSToolbarView *)view {
    self = [super initWithFrame:NSZeroRect];
    if (self) {
        objc_setAssociatedObject(self, &PearsToolbarViewerItemKey, item, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &PearsToolbarViewerToolbarViewKey, view, OBJC_ASSOCIATION_ASSIGN);
        objc_setAssociatedObject(self, &PearsToolbarViewerVisibilityKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (item.view != nil) [self addSubview:item.view];
    }
    return self;
}
- (NSToolbarItem *)item { return objc_getAssociatedObject(self, &PearsToolbarViewerItemKey); }
- (BOOL)isVisible { return [objc_getAssociatedObject(self, &PearsToolbarViewerVisibilityKey) boolValue] && !self.item.isHidden; }
- (void)layout {
    NSView *content = self.item.view;
    if (content != nil) content.frame = self.bounds;
    [super layout];
}
- (NSSize)minSize { return self.item.minSize; }
- (NSSize)maxSize { return self.item.maxSize; }
- (BOOL)isSpace {
    return [self.item.itemIdentifier isEqualToString:@"NSToolbarSpaceItem"] ||
           [self.item.itemIdentifier isEqualToString:@"NSToolbarFlexibleSpaceItem"];
}
- (void)mouseDown:(NSEvent *)event {
    (void)event;
    id target = self.item.target;
    SEL action = self.item.action;
    if (target != nil && action != NULL && [target respondsToSelector:action])
        (void)[NSApp sendAction:action to:target from:self];
}
@end
