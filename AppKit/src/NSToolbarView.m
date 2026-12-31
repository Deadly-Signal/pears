// SPDX-License-Identifier: MIT
#import <AppKit/NSToolbarExtras.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <objc/runtime.h>

static char PearsToolbarViewToolbarKey;
static char PearsToolbarViewItemsKey;

@implementation NSToolbarView
// TODO: Replace the compact frame tiler with Tahoe's NSBarLayout constraint model.
- (NSToolbar *)toolbar { return objc_getAssociatedObject(self, &PearsToolbarViewToolbarKey); }
- (void)setToolbar:(NSToolbar *)toolbar { objc_setAssociatedObject(self, &PearsToolbarViewToolbarKey, toolbar, OBJC_ASSOCIATION_ASSIGN); [self layout]; }
- (BOOL)isFlipped { return YES; }
- (void)layout {
    NSArray *items = self.toolbar.visibleItems ?: @[];
    double x = 0.0, height = NSHeight(self.bounds);
    NSMutableArray *views = [NSMutableArray array];
    for (NSToolbarItem *item in items) {
        NSView *view = item.view;
        if (view == nil) continue;
        double width = NSWidth(view.frame);
        if (width <= 0.0) width = item.minSize.width > 0.0 ? item.minSize.width : 32.0;
        view.frame = NSMakeRect(x, 0.0, width, height);
        x += width;
        [views addObject:view];
    }
    for (NSView *view in [self.subviews copy]) if (![views containsObject:view]) [view removeFromSuperview];
    for (NSView *view in views) if (view.superview != self) [self addSubview:view];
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
