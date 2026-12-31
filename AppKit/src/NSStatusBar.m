// SPDX-License-Identifier: MIT
#import <AppKit/NSStatusBar.h>
#import <AppKit/NSStatusItem.h>
#import <AppKit/NSStatusBarButton.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSView.h>
#import <AppKit/NSScreen.h>
#import <AppKit/NSApplication.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <dispatch/dispatch.h>
#import <math.h>

static char PearsStatusBarWindowKey;
static char PearsSystemStatusBarIdentityKey;
static char PearsStatusBarNotificationObserverKey;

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
    static dispatch_once_t onceToken;
    static NSStatusBar *bar;
    dispatch_once(&onceToken, ^{
        bar = [[NSStatusBar alloc] init];
        objc_setAssociatedObject(bar, &PearsSystemStatusBarIdentityKey, bar,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    });
    return objc_getAssociatedObject(bar, &PearsSystemStatusBarIdentityKey) == bar
        ? bar : nil;
}

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        // NSPointerArray is the measured ivar type; NSMutableArray supplies the
        // required strong, ordered ownership semantics on this Foundation.
        _items = (NSPointerArray *)[[NSMutableArray alloc] init];
    }
    return self;
}

- (BOOL)isVertical { return NO; }
- (double)thickness { return 24.0; }

- (NSRect)pearsItemFrameAtOffset:(double)offset
                           width:(double)width
                          height:(double)height
{
    return self.isVertical
        ? NSMakeRect(0.0, offset, height, width)
        : NSMakeRect(offset, 0.0, width, height);
}

- (NSArray *)_statusItems
{
    // Return a point-in-time view: callers may retain or enumerate this array
    // while subsequent status-item operations update the bar's live collection.
    return [(NSArray *)_items copy];
}

- (NSUInteger)numberOfStatusItems
{
    return [(NSArray *)_items count];
}

- (NSStatusItem *)statusItemAtIndex:(NSUInteger)index
{
    NSArray *items = (NSArray *)_items;
    return index < items.count ? items[index] : nil;
}

- (NSInteger)indexOfStatusItem:(NSStatusItem *)item
{
    if (item == nil)
        return -1;
    NSArray *items = (NSArray *)_items;
    NSUInteger count = items.count;
    for (NSUInteger index = 0; index < count; index++) {
        if (items[index] == item)
            return (NSInteger)index;
    }
    return -1;
}

- (NSRect)pearsFrameForScreen:(NSScreen *)screen
{
    NSRect frame = screen.frame;
    if (!isfinite(frame.origin.x) || !isfinite(frame.origin.y) ||
        !isfinite(frame.size.width) || !isfinite(frame.size.height) ||
        frame.size.width <= 0.0 || frame.size.height <= 0.0)
        return NSZeroRect;
    double height = fmin(self.thickness, frame.size.height);
    // AppKit's configured menu-bar edge is the top edge; visibleFrame also
    // includes Dock reservations and therefore cannot reliably infer an edge.
    return NSMakeRect(NSMinX(frame), NSMaxY(frame) - height,
                      frame.size.width, height);
}

- (NSScreen *)pearsMenuBarScreen
{
    // NSScreen's main screen is the configured primary/menu-bar display in
    // this implementation. Keep the selection in one place so layout and
    // initial window creation always use identical display state.
    NSScreen *screen = [NSScreen mainScreen];
    if (screen != nil)
        return screen;
    NSArray *screens = [NSScreen screens];
    return screens.count > 0 ? screens[0] : nil;
}

- (void)pearsSynchronizeWindowGeometry:(NSWindow *)window
{
    NSScreen *screen = [self pearsMenuBarScreen];
    if (screen == nil || window == nil)
        return;
    NSRect frame = [self pearsFrameForScreen:screen];
    if (NSWidth(frame) <= 0.0 || NSHeight(frame) <= 0.0)
        return;
    if (!NSEqualRects(window.frame, frame))
        [window setFrame:frame display:NO];

    NSView *root = window.contentView;
    if (root != nil && !NSEqualSizes(root.frame.size, frame.size))
        [root setFrameSize:frame.size];
}

- (NSWindow *)pearsStatusWindowCreatingIfNeeded
{
    NSWindow *window = objc_getAssociatedObject(self, &PearsStatusBarWindowKey);
    if (window != nil)
        return window;
    NSScreen *screen = [self pearsMenuBarScreen];
    if (screen == nil)
        return nil;
    NSRect frame = [self pearsFrameForScreen:screen];
    if (NSWidth(frame) <= 0.0 || NSHeight(frame) <= 0.0)
        return nil;
    double height = NSHeight(frame);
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
    // Keep the status window attached to current display geometry and spaces.
    // NSWorkspace notifications are optional on reduced Foundation builds.
    Class workspaceClass = NSClassFromString(@"NSWorkspace");
    id workspace = workspaceClass != Nil &&
        [workspaceClass respondsToSelector:@selector(sharedWorkspace)]
        ? ((id (*)(id, SEL))objc_msgSend)(workspaceClass,
                                         @selector(sharedWorkspace)) : nil;
    id center = [workspace respondsToSelector:@selector(notificationCenter)]
        ? ((id (*)(id, SEL))objc_msgSend)(workspace,
                                         @selector(notificationCenter)) : nil;
    SEL addObserver = @selector(addObserver:selector:name:object:);
    if (center != nil && [center respondsToSelector:addObserver]) {
        id observer = ((id (*)(id, SEL, id, SEL, id, id))objc_msgSend)(
            center, addObserver, self, @selector(pearsActiveSpaceDidChange:),
            @"NSWorkspaceActiveSpaceDidChangeNotification", nil);
        objc_setAssociatedObject(self, &PearsStatusBarNotificationObserverKey,
                                 observer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    // The primary display can change without a Space transition. Observe the
    // application notification too so the bar moves to the new main screen.
    Class notificationCenterClass = NSClassFromString(@"NSNotificationCenter");
    id applicationCenter = notificationCenterClass != Nil &&
        [notificationCenterClass respondsToSelector:@selector(defaultCenter)]
        ? ((id (*)(id, SEL))objc_msgSend)(notificationCenterClass,
                                         @selector(defaultCenter)) : nil;
    if (applicationCenter != nil &&
        [applicationCenter respondsToSelector:addObserver]) {
        ((id (*)(id, SEL, id, SEL, id, id))objc_msgSend)(
            applicationCenter, addObserver, self,
            @selector(pearsActiveSpaceDidChange:),
            @"NSApplicationDidChangeScreenParametersNotification", nil);
    }
    [candidate makeKeyAndOrderFront:nil];
    return candidate;
}

- (void)pearsActiveSpaceDidChange:(id)notification
{
    (void)notification;
    NSWindow *window = objc_getAssociatedObject(self, &PearsStatusBarWindowKey);
    [self pearsSynchronizeWindowGeometry:window];
    [window orderFront:nil];
    [self pearsLayoutItems];
}

- (double)pearsWidthForItem:(NSStatusItem *)item
{
    double length = item.length;
    if (length == -2.0)
        return self.thickness;
    if (length == -1.0) {
        NSStatusBarButton *button = item.button;
        id cell = button.cell;
        NSSize measured = NSZeroSize;
        SEL sizeSelector = @selector(cellSize);
        if ([cell respondsToSelector:sizeSelector])
            measured = ((NSSize (*)(id, SEL))objc_msgSend)(cell, sizeSelector);
        else if (button != nil)
            measured = button.fittingSize;
        double contentWidth = measured.width;
        if (!isfinite(contentWidth) || contentWidth < 0.0)
            contentWidth = 0.0;
        return fmin(512.0, fmax(self.thickness, contentWidth));
    }
    return fmin(2048.0, fmax(12.0, length));
}

- (void)pearsLayoutItems
{
    NSWindow *window = objc_getAssociatedObject(self, &PearsStatusBarWindowKey);
    [self pearsSynchronizeWindowGeometry:window];
    NSView *root = window.contentView;
    if (root == nil)
        return;
    BOOL vertical = self.isVertical;
    double extent = vertical ? NSHeight(root.bounds) : NSWidth(root.bounds);
    double crossAxis = vertical ? NSWidth(root.bounds) : NSHeight(root.bounds);
    double cursor = extent;
    NSArray *items = [(NSArray *)_items copy];
    // Status items are packed toward the trailing edge in insertion order.
    // Snapshotting prevents an item's callback from invalidating enumeration.
    for (NSStatusItem *item in items) {
        NSStatusBarButton *button = item.button;
        if (button == nil)
            continue;
        BOOL visible = item.isVisible;
        NSView *view = item.view ?: (NSView *)button;
        if (!visible) {
            button.hidden = YES;
            view.hidden = YES;
            continue;
        }
        NSRect frame = view.frame;
        double itemLength = item.view != nil
            ? (vertical ? NSHeight(frame) : NSWidth(frame))
            : [self pearsWidthForItem:item];
        if (!isfinite(itemLength) || itemLength < 0.0)
            itemLength = 0.0;
        itemLength = fmin(itemLength, cursor);
        cursor -= itemLength;
        button.hidden = itemLength <= 0.0 || crossAxis <= 0.0;
        view.hidden = button.hidden;
        [view setFrame:[self pearsItemFrameAtOffset:cursor
                                              width:itemLength
                                             height:crossAxis]];
    }
}

- (void)pearsStatusItemDidChange:(NSStatusItem *)item
{
    (void)item;
    [self pearsLayoutItems];
}

- (void)pearsAttachStatusItemView:(NSView *)view
{
    if (view == nil)
        return;
    NSView *root = [self pearsStatusWindowCreatingIfNeeded].contentView;
    if (root != nil && view.superview != root)
        [root addSubview:view];
    [self pearsLayoutItems];
}

- (void)_statusItemIsDeallocing:(NSStatusItem *)item
{
    if (item == nil)
        return;

    NSMutableArray *items = (NSMutableArray *)_items;
    NSUInteger count = items.count;
    for (NSUInteger index = 0; index < count; index++) {
        if (items[index] != item)
            continue;

        // A deallocating item cannot be kept alive merely to complete normal
        // unbinding. Remove its owning slot first, then detach the button.
        [items removeObjectAtIndex:index];
        [item.button removeFromSuperview];
        [item.view removeFromSuperview];
        [item pearsBindStatusBar:nil window:nil button:nil];
        [self pearsLayoutItems];
        return;
    }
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
    // Keep insertion order stable and reject duplicate item identity if a
    // future factory path reuses an item rather than constructing one here.
    if ([self indexOfStatusItem:item] >= 0)
        return nil;
    [(NSMutableArray *)_items addObject:item];
    [window.contentView addSubview:button];
    [self pearsLayoutItems];
    return item;
}

- (void)removeStatusItem:(NSStatusItem *)item
{
    if (item == nil || item.statusBar != self)
        return;
    NSMutableArray *items = (NSMutableArray *)_items;
    NSUInteger count = items.count;
    for (NSUInteger index = 0; index < count; index++) {
        if (items[index] != item)
            continue;
        // Remove ownership first so callbacks caused by view detachment cannot
        // observe or remove this item a second time. The method argument keeps
        // the item alive until it is fully unbound.
        [items removeObjectAtIndex:index];
        [item.button removeFromSuperview];
        [item.view removeFromSuperview];
        [item pearsBindStatusBar:nil window:nil button:nil];
        [self pearsLayoutItems];
        return;
    }
}
@end
