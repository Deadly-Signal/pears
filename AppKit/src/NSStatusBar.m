// SPDX-License-Identifier: MIT
#import <AppKit/NSStatusBar.h>
#import <AppKit/NSStatusItem.h>
#import <AppKit/NSStatusBarButton.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSView.h>
#import <AppKit/NSScreen.h>
#import <Foundation/NSPointerArray.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>
#import <math.h>

static char PearsStatusBarWindowKey;

@interface NSStatusItem (PearsStatusBarBinding)
- (void)pearsBindStatusBar:(NSStatusBar *)statusBar window:(NSWindow *)window
                    button:(NSStatusBarButton *)button;
@end

@interface PearsStatusBarWindow : NSWindow
@end

@implementation PearsStatusBarWindow
- (BOOL)canBecomeKeyWindow { return NO; }
- (BOOL)canBecomeMainWindow { return NO; }
@end

@implementation NSStatusBar
+ (instancetype)systemStatusBar
{
    static NSStatusBar *bar;
    @synchronized (self) {
        if (bar == nil)
            bar = [[self alloc] init];
    }
    return bar;
}

- (instancetype)init
{
    self = [super init];
    if (self != nil)
        _items = [NSPointerArray strongObjectsPointerArray];
    return self;
}

- (BOOL)isVertical { return NO; }
- (double)thickness { return 24.0; }

- (NSWindow *)pearsStatusWindowCreatingIfNeeded
{
    NSWindow *window = objc_getAssociatedObject(self, &PearsStatusBarWindowKey);
    if (window != nil)
        return window;
    NSScreen *screen = [NSScreen mainScreen];
    if (screen == nil)
        return nil;
    NSRect screenFrame = screen.frame;
    // TODO: Follow per-display menu-bar placement and active-space changes.
    double height = self.thickness;
    NSRect frame = NSMakeRect(NSMinX(screenFrame), NSMaxY(screenFrame) - height,
                              NSWidth(screenFrame), height);
    NSWindow *candidate = [[PearsStatusBarWindow alloc]
        initWithContentRect:frame styleMask:0 backing:2 defer:NO];
    if (candidate == nil)
        return nil;
    NSView *root = [[NSView alloc] initWithFrame:NSMakeRect(0.0, 0.0,
                                                           NSWidth(frame), height)];
    if (root == nil)
        return nil;
    candidate.title = @"";
    candidate.contentView = root;
    objc_setAssociatedObject(self, &PearsStatusBarWindowKey, candidate,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [candidate makeKeyAndOrderFront:nil];
    return candidate;
}

- (double)pearsWidthForItem:(NSStatusItem *)item
{
    double length = item.length;
    if (length == -2.0)
        return self.thickness;
    if (length == -1.0) {
        double titleWidth = (double)item.title.length * 8.0 + 16.0;
        return fmin(512.0, fmax(self.thickness, titleWidth));
    }
    return fmin(2048.0, fmax(12.0, length));
}

- (void)pearsLayoutItems
{
    NSWindow *window = objc_getAssociatedObject(self, &PearsStatusBarWindowKey);
    NSView *root = window.contentView;
    if (root == nil)
        return;
    double right = NSWidth(root.bounds);
    for (NSStatusItem *item in [(NSPointerArray *)_items allObjects]) {
        NSStatusBarButton *button = item.button;
        if (button == nil || !item.isVisible)
            continue;
        double width = [self pearsWidthForItem:item];
        right = fmax(0.0, right - width);
        [button setFrame:NSMakeRect(right, 0.0, width, self.thickness)];
    }
}

- (void)pearsStatusItemDidChange:(NSStatusItem *)item
{
    (void)item;
    [self pearsLayoutItems];
}

- (NSStatusItem *)statusItemWithLength:(double)length
{
    if (!isfinite(length) || length < -2.0)
        return nil;
    NSWindow *window = [self pearsStatusWindowCreatingIfNeeded];
    if (window == nil)
        return nil;
    NSStatusItem *item = [[NSStatusItem alloc] init];
    if (item == nil)
        return nil;
    item.length = length;
    NSStatusBarButton *button = [[NSStatusBarButton alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, self.thickness, self.thickness)
        inStatusBar:self];
    if (button == nil)
        return nil;
    [item pearsBindStatusBar:self window:window button:button];
    [(NSPointerArray *)_items addPointer:(__bridge void *)item];
    [window.contentView addSubview:button];
    [self pearsLayoutItems];
    return item;
}

- (void)removeStatusItem:(NSStatusItem *)item
{
    if (item == nil)
        return;
    NSPointerArray *items = (NSPointerArray *)_items;
    for (NSUInteger index = 0; index < items.count; index++) {
        if ((__bridge id)[items pointerAtIndex:index] != item)
            continue;
        [item.button removeFromSuperview];
        [item pearsBindStatusBar:nil window:nil button:nil];
        [items removePointerAtIndex:index];
        [items compact];
        [self pearsLayoutItems];
        return;
    }
}
@end
