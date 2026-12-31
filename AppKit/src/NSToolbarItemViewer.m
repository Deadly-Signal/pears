// SPDX-License-Identifier: MIT
#import <AppKit/NSToolbarExtras.h>
#import <AppKit/NSApplication.h>
#import <Foundation/NSNumber.h>
#import <math.h>
#import <objc/runtime.h>

static char PearsToolbarViewerItemKey;
static char PearsToolbarViewerToolbarViewKey;
static char PearsToolbarViewerVisibilityKey;

@implementation NSToolbarItemViewer
// Private label-stack, badge, and drag presentation require Tahoe-owned models;
// this viewer intentionally manages only the public NSToolbarItem view.
- (instancetype)initWithItem:(NSToolbarItem *)item forToolbarView:(NSToolbarView *)view {
    self = [super initWithFrame:NSZeroRect];
    if (self) {
        objc_setAssociatedObject(self, &PearsToolbarViewerItemKey, item, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &PearsToolbarViewerToolbarViewKey, view, OBJC_ASSOCIATION_ASSIGN);
        objc_setAssociatedObject(self, &PearsToolbarViewerVisibilityKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (item.view != nil)
            [self addSubview:item.view];
    }
    return self;
}
- (NSToolbarItem *)item { return objc_getAssociatedObject(self, &PearsToolbarViewerItemKey); }
- (BOOL)isVisible { return [objc_getAssociatedObject(self, &PearsToolbarViewerVisibilityKey) boolValue] && !self.item.isHidden; }
- (void)layout {
    NSView *content = self.item.view;
    for (NSView *subview in [self.subviews copy])
        if (subview != content)
            [subview removeFromSuperview];
    if (content != nil) {
        if (content.superview != self)
            [self addSubview:content];
        NSRect frame = self.bounds;
        NSSize minimum = self.item.minSize;
        NSSize maximum = self.item.maxSize;
        if (minimum.width > 0.0 && isfinite(minimum.width))
            frame.size.width = fmax(frame.size.width, minimum.width);
        if (maximum.width > 0.0 && isfinite(maximum.width))
            frame.size.width = fmin(frame.size.width, maximum.width);
        if (minimum.height > 0.0 && isfinite(minimum.height))
            frame.size.height = fmax(frame.size.height, minimum.height);
        if (maximum.height > 0.0 && isfinite(maximum.height))
            frame.size.height = fmin(frame.size.height, maximum.height);
        frame.origin.x = (NSWidth(self.bounds) - frame.size.width) * 0.5;
        frame.origin.y = (NSHeight(self.bounds) - frame.size.height) * 0.5;
        content.frame = frame;
    }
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
    if (!self.isVisible || !self.item.isEnabled)
        return;
    id target = self.item.target;
    SEL action = self.item.action;
    if (target != nil && action != NULL && [target respondsToSelector:action])
        (void)[NSApp sendAction:action to:target from:self];
}
@end
