// SPDX-License-Identifier: MIT
#import <AppKit/NSToolbarExtras.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <math.h>
#import <objc/runtime.h>

static char PearsToolbarViewToolbarKey;
static char PearsToolbarViewItemsKey;

@implementation NSToolbarView
// Frame-based sizing honors item bounds until the private NSBarLayout engine is
// available; item ordering and view ownership remain derived from visibleItems.
- (NSToolbar *)toolbar { return objc_getAssociatedObject(self, &PearsToolbarViewToolbarKey); }
- (void)setToolbar:(NSToolbar *)toolbar { objc_setAssociatedObject(self, &PearsToolbarViewToolbarKey, toolbar, OBJC_ASSOCIATION_ASSIGN); [self layout]; }
- (BOOL)isFlipped { return YES; }
- (void)layout {
    NSArray *items = self.toolbar.visibleItems ?: @[];
    double x = 0.0;
    double height = fmax(0.0, NSHeight(self.bounds));
    NSMutableArray *views = [NSMutableArray array];
    for (NSToolbarItem *item in items) {
        NSView *view = item.view;
        if (view == nil)
            continue;
        double width = NSWidth(view.frame);
        if (!isfinite(width) || width <= 0.0)
            width = item.minSize.width > 0.0 ? item.minSize.width : 32.0;
        if (item.maxSize.width > 0.0 && isfinite(item.maxSize.width))
            width = fmin(width, item.maxSize.width);
        if (item.minSize.width > 0.0 && isfinite(item.minSize.width))
            width = fmax(width, item.minSize.width);
        double itemHeight = height;
        if (item.minSize.height > 0.0 && isfinite(item.minSize.height))
            itemHeight = fmax(itemHeight, item.minSize.height);
        if (item.maxSize.height > 0.0 && isfinite(item.maxSize.height))
            itemHeight = fmin(itemHeight, item.maxSize.height);
        view.frame = NSMakeRect(x, (height - itemHeight) * 0.5, width,
                                itemHeight);
        x += width;
        [views addObject:view];
    }
    for (NSView *view in [self.subviews copy])
        if (![views containsObject:view])
            [view removeFromSuperview];
    for (NSView *view in views)
        if (view.superview != self)
            [self addSubview:view];
    for (NSUInteger index = 0; index < views.count; index++)
        [views[index] setNextKeyView:index + 1 < views.count ?
            views[index + 1] : nil];
    objc_setAssociatedObject(self, &PearsToolbarViewItemsKey, views, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [super layout];
}
- (void)removeToolbarItem:(NSToolbarItem *)item { [item.view removeFromSuperview]; [self layout]; }
- (NSView *)hitTest:(NSPoint)point {
    NSView *hit = [super hitTest:point];
    return hit ?: (NSPointInRect(point, self.bounds) ? self : nil);
}
- (void)drawRect:(NSRect)rect {
    (void)rect;
    [[NSColor windowBackgroundColor] setFill];
    NSRectFill(self.bounds);
}
@end
