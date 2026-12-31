// SPDX-License-Identifier: MIT
#import <AppKit/NSWindow.h>
#import <AppKit/NSAppearance.h>
#import <AppKit/NSAnimation.h>
#import <Foundation/NSTimer.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSRunLoop.h>
#import <AppKit/NSView.h>
#import <AppKit/NSViewController.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSScreen.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSDesktopConstants.h>
#import <AppKit/NSToolbar.h>
#import <AppKit/NSTextField.h>
#import <AppKit/NSText.h>
#import <AppKit/NSControl.h>
#import <AppKit/NSButtonCell.h>
#import <Foundation/NSString.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSUserDefaults.h>
#import <Foundation/NSValue.h>
#import <CoreGraphics/CGBitmapContext.h>
#import <CoreGraphics/CGColorSpace.h>
#import <objc/runtime.h>
#import <objc/message.h>
#include <limits.h>
#include <float.h>
#include <math.h>
#include <stdio.h>
#include "window/window_backend.h"
#include "window/ws_window_backend.h"
#include "ws_client.h"
#include "window/ws_transport.h"
#include "window/responder_transition.h"
#include "window/key_dispatch.h"
#include "window/window_events.h"

@interface NSView (PearsTrackingRectDispatch)
- (void)pearsUpdateTrackingRectsForEvent:(NSEvent *)event;
@end
@interface NSView (PearsWindowContentLifecycle)
- (void)pearsNotifyWindowTransition:(NSWindow *)window willMove:(BOOL)willMove;
- (BOOL)canBecomeKeyView;
@end
#include "window/bitmap_draw.h"
#include "window/view_render.h"
#include "window/window_chrome.h"
#include "window/event_geometry.h"
#include "window/window_geometry.h"

NSString * const NSWindowDidChangeEffectiveAppearanceNotification =
    @"NSWindowDidChangeEffectiveAppearanceNotification";

@interface NSWindow (PearsDrawing)
- (int)pearsFlushSurface;
- (NSPoint)pearsLocationFromServer:(NSPoint)point;
- (void)pearsPostDidResizeNotification;
@end
@interface NSWindow (PearsScreenTracking)
- (void)pearsUpdateScreenChange;
@end
@interface NSWindow (PearsMovability)
- (BOOL)isMovable;
- (void)setMovable:(BOOL)movable;
@end
@interface NSWindow (PearsAutomaticKeyViewLoop)
- (void)_recalculateKeyViewLoopIfNeeded;
- (NSView *)pearsAutomaticKeyViewFollowingView:(NSView *)view backwards:(BOOL)backwards;
@end
@interface NSWindow (PearsFieldEditor)
- (id)fieldEditor:(BOOL)create forObject:(id)object;
- (void)pearsClearFieldEditorForOwner:(id)owner;
@end

@interface NSToolbar (PearsWindowWidth)
- (void)pearsSetAvailableWidth:(double)width;
- (NSView *)pearsToolbarView;
- (double)pearsToolbarHeight;
- (void)pearsSetLogicalWindow:(NSWindow *)window;
@end

@interface NSApplication (PearsWindowLifecycle)
- (void)pearsWindowDidBecomeKey:(NSWindow *)window;
- (void)pearsWindowDidResignKey:(NSWindow *)window;
- (void)pearsWindowDidBecomeMain:(NSWindow *)window;
- (void)pearsWindowDidResignMain:(NSWindow *)window;
- (void)pearsWindowDidClose:(NSWindow *)window;
- (void)pearsWindowDidResignKeyExternally:(NSWindow *)window;
@end

typedef struct {
    __unsafe_unretained NSWindow *window;
    __unsafe_unretained NSView *view;
} PearsDrawContext;

// Backend-only state is kept out of NSWindow's ABI-visible instance layout.
@interface PearsNSWindowState : NSObject {
@public
    PearsWindow window;
    PearsWSTransport transport;
    PearsSurface surface;
    uint64_t eventToken;
    BOOL changingFirstResponder;
    BOOL displaying;
    BOOL closePending;
    int hoveredChromeButton;
    int pressedChromeButton;
    BOOL miniaturized;
    BOOL zoomed;
    BOOL fullScreen;
    BOOL zoomedBeforeFullScreen;
    NSRect frameBeforeFullScreen;
    NSWindowCollectionBehavior collectionBehavior;
    NSWindowStyleMask styleMask;
    BOOL autorecalculatesKeyViewLoop;
    BOOL changingKeyWindow;
    BOOL changingMainWindow;
    BOOL draggingTitlebar;
    NSArray<NSView *> *automaticKeyViewLoop;
    NSRect frameBeforeMiniaturize;
    NSRect frameBeforeZoom;
    double screenHeight;
    double previousBackingScale;
    NSString *title;
    NSWindowTitleVisibility titleVisibility;
    BOOL titlebarAppearsTransparent;
    NSView *documentContentView;
    NSView *toolbarContentHost;
    __weak NSView *mouseDownViews[32];
    NSViewController *contentViewController;
    NSSize minimumSize;
    NSSize maximumSize;
    NSSize contentAspectRatio;
    NSString *representedFilename;
}
@end

@implementation PearsNSWindowState
@end

static char pearsNSWindowStateKey;
static char pearsNSWindowAppearanceKey;
static char pearsNSWindowSheetsKey;
static char pearsNSWindowSheetParentKey;
static char pearsNSWindowSheetCompletionKey;
static char pearsNSWindowClosingKey;
static char pearsNSWindowWillClosePostedKey;
static char pearsNSWindowMovableKey;
static char pearsNSWindowAnimationKey;
static char pearsNSWindowAnimationTimerKey;
static char pearsNSWindowAnimationStartKey;
static char pearsNSWindowAnimationTargetKey;
static char pearsNSWindowAnimationDisplayKey;
static char pearsNSWindowAnimationStartDateKey;
static NSString *frame_defaults_key(NSString *name)
{
    if (name.length == 0)
        return nil;
    return [@"NSWindow Frame " stringByAppendingString:name];
}

@interface PearsWindowSheetParent : NSObject
@property (nonatomic, weak) NSWindow *window;
@end
@implementation PearsWindowSheetParent
@end

static NSWindow *sheet_parent(NSWindow *sheet)
{
    PearsWindowSheetParent *parent = objc_getAssociatedObject(sheet,
                                                               &pearsNSWindowSheetParentKey);
    return parent.window;
}

static BOOL sheet_relationship_would_cycle(NSWindow *parent, NSWindow *sheet)
{
    // A sheet may itself own sheets, but adding one of its ancestors below it
    // would make parent traversal and close-time unwinding non-terminating.
    for (NSWindow *ancestor = parent; ancestor != nil; ancestor = sheet_parent(ancestor)) {
        if (ancestor == sheet)
            return YES;
    }
    return NO;
}

static NSMutableArray *mutable_sheets(NSWindow *window, BOOL create)
{
    NSMutableArray *sheets = objc_getAssociatedObject(window, &pearsNSWindowSheetsKey);
    if (!sheets && create) {
        sheets = [[NSMutableArray alloc] init];
        objc_setAssociatedObject(window, &pearsNSWindowSheetsKey, sheets,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return sheets;
}

static BOOL window_is_closing(NSWindow *window)
{
    return [objc_getAssociatedObject(window, &pearsNSWindowClosingKey) boolValue];
}

static void set_window_closing(NSWindow *window, BOOL closing)
{
    objc_setAssociatedObject(window, &pearsNSWindowClosingKey,
                             closing ? @YES : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (!closing)
        objc_setAssociatedObject(window, &pearsNSWindowWillClosePostedKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void notify_window_delegate(NSWindow *window, NSString *notification,
                                   SEL selector)
{
    NSNotification *event = [NSNotification notificationWithName:notification
                                                           object:window
                                                         userInfo:nil];
    [[NSNotificationCenter defaultCenter] postNotification:event];
    id delegate = window.delegate;
    if (delegate != nil && [delegate respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(delegate, selector, event);
}

static void notify_view_appearance_change(NSView *view, NSMutableArray *visited)
{
    if (view == nil || [visited indexOfObjectIdenticalTo:view] != NSNotFound)
        return;
    [visited addObject:view];
    [view viewDidChangeEffectiveAppearance];
    for (NSView *child in view.subviews)
        notify_view_appearance_change(child, visited);
}

static int current_server_screen_height(void)
{
    ws_conn *connection = pears_ws_shared_connection();
    int width = 0, height = 0;
    if (connection == NULL || ws_conn_screen(connection, &width, &height) != 0 ||
        width <= 0 || height <= 0)
        return -1;
    (void)width;
    return height;
}

static int window_frame_to_server(NSRect frame, double fallbackHeight,
                                  PearsWindowRect *server)
{
    NSArray *screens = [NSScreen screens];
    if (screens.count != 0) {
        NSRect desktop = NSZeroRect;
        BOOL hasDesktop = NO;
        for (NSScreen *screen in screens) {
            NSRect candidate = screen.frame;
            if (!isfinite(candidate.origin.x) || !isfinite(candidate.origin.y) ||
                !isfinite(candidate.size.width) || !isfinite(candidate.size.height) ||
                NSWidth(candidate) <= 0.0 || NSHeight(candidate) <= 0.0)
                continue;
            if (!hasDesktop) {
                desktop = candidate;
                hasDesktop = YES;
            } else {
                double left = fmin(NSMinX(desktop), NSMinX(candidate));
                double bottom = fmin(NSMinY(desktop), NSMinY(candidate));
                double right = fmax(NSMaxX(desktop), NSMaxX(candidate));
                double top = fmax(NSMaxY(desktop), NSMaxY(candidate));
                desktop = NSMakeRect(left, bottom, right - left, top - bottom);
            }
        }
        if (hasDesktop)
            return pears_window_rect_to_server_in_desktop(
                (PearsWindowRect){frame.origin.x, frame.origin.y,
                                  frame.size.width, frame.size.height},
                (PearsWindowRect){desktop.origin.x, desktop.origin.y,
                                  desktop.size.width, desktop.size.height}, server);
    }
    // TODO: Replace this fallback only when WindowServer publishes per-display
    // origins and dimensions; its current screen query exposes only one height.
    return pears_window_rect_to_server(
        (PearsWindowRect){frame.origin.x, frame.origin.y,
                          frame.size.width, frame.size.height},
        fallbackHeight, server);
}

static int set_server_window_level(uint32_t identifier, int level)
{
    if (identifier == 0)
        return -1;
    ws_conn *connection = pears_ws_shared_connection();
    if (connection == NULL)
        return -1;
    ws_win handle = {.id = identifier};
    return ws_win_set_level(connection, &handle, level);
}

static PearsNSWindowState *window_state(NSWindow *window)
{
    PearsNSWindowState *state = objc_getAssociatedObject(window, &pearsNSWindowStateKey);
    if (!state) {
        state = [[PearsNSWindowState alloc] init];
        state->title = @"";
        state->hoveredChromeButton = -1;
        state->pressedChromeButton = -1;
        state->autorecalculatesKeyViewLoop = YES;
        state->maximumSize = NSMakeSize(DBL_MAX, DBL_MAX);
        objc_setAssociatedObject(window, &pearsNSWindowStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

#define _window (window_state(self)->window)
#define _transport (window_state(self)->transport)
#define _surface (window_state(self)->surface)
#define _eventToken (window_state(self)->eventToken)
#define _changingFirstResponder (window_state(self)->changingFirstResponder)
#define _displaying (window_state(self)->displaying)
#define _closePending (window_state(self)->closePending)
#define _screenHeight (window_state(self)->screenHeight)
#define _title (window_state(self)->title)
#define _mouseDownViews (window_state(self)->mouseDownViews)

static BOOL view_is_enabled_for_key_loop(NSView *view)
{
    return [view canBecomeKeyView];
}

static void append_key_loop_views(NSView *view, NSWindow *window,
                                 NSMutableArray<NSView *> *orderedViews,
                                 NSMutableArray<NSView *> *visitedViews)
{
    if (view == nil || [visitedViews indexOfObjectIdenticalTo:view] != NSNotFound)
        return;
    [visitedViews addObject:view];
    if (view.window == window && [view canBecomeKeyView]) {
        [orderedViews addObject:view];
    }
    for (NSView *child in view.subviews)
        append_key_loop_views(child, window, orderedViews, visitedViews);
}

static NSView *next_automatic_key_view(NSWindow *window, NSView *view, BOOL backwards)
{
    PearsNSWindowState *state = window_state(window);
    NSArray<NSView *> *loop = state->automaticKeyViewLoop;
    if (loop.count == 0)
        return nil;
    NSUInteger currentIndex = view == nil ? NSNotFound :
        [loop indexOfObjectIdenticalTo:view];
    if (currentIndex == NSNotFound)
        return backwards ? loop.lastObject : loop.firstObject;
    if (backwards)
        return loop[(currentIndex + loop.count - 1) % loop.count];
    return loop[(currentIndex + 1) % loop.count];
}

static void *create_bitmap_context(void *context, const PearsWSBitmap *bitmap)
{
    (void)context;
    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    if (!colorSpace)
        return NULL;
    CGContextRef graphics = CGBitmapContextCreate(bitmap->pixels, bitmap->width,
        bitmap->height, 8, bitmap->stride, colorSpace,
        kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little);
    CGColorSpaceRelease(colorSpace);
    return graphics;
}
static int draw_content(void *context, void *graphics)
{
    NSView *view = ((PearsDrawContext *)context)->view;
    NSGraphicsContext *previous = [NSGraphicsContext currentContext];
    NSGraphicsContext *current = [[NSGraphicsContext alloc] initWithCGContext:(CGContextRef)graphics];
    [NSGraphicsContext setCurrentContext:current];
    if ([NSGraphicsContext currentContext] != current)
        return -1;
    int result = 0;
    @try {
        result = pears_render_view_tree(view, (CGContextRef)graphics);
        if (result == 0) {
            NSRect bounds = view.bounds;
            NSWindow *window = ((PearsDrawContext *)context)->window;
            PearsNSWindowState *state = window_state(window);
            result = pears_draw_window_chrome(((PearsDrawContext *)context)->window,
                (CGContextRef)graphics, bounds.size.width, bounds.size.height,
                state->hoveredChromeButton, state->pressedChromeButton);
        }
    } @catch (id exception) {
        (void)exception;
        result = -1;
    } @finally {
        [NSGraphicsContext setCurrentContext:previous];
    }
    return result;
}
static void destroy_bitmap_context(void *context, void *graphics)
{
    (void)context;
    CGContextRelease((CGContextRef)graphics);
}
static int flush_window_surface(void *context)
{
    return [((PearsDrawContext *)context)->window pearsFlushSurface];
}


static void send_key_down(void *context, void *event)
{
    [(__bridge NSResponder *)context keyDown:(__bridge NSEvent *)event];
}
static void send_key_up(void *context, void *event)
{
    [(__bridge NSResponder *)context keyUp:(__bridge NSEvent *)event];
}
static void send_flags_changed(void *context, void *event)
{
    [(__bridge NSResponder *)context flagsChanged:(__bridge NSEvent *)event];
}
static void send_mouse_down(void *context, void *event)
{
    [(__bridge NSResponder *)context mouseDown:(__bridge NSEvent *)event];
}
static void send_mouse_up(void *context, void *event)
{
    [(__bridge NSResponder *)context mouseUp:(__bridge NSEvent *)event];
}
static void send_mouse_moved(void *context, void *event)
{
    [(__bridge NSResponder *)context mouseMoved:(__bridge NSEvent *)event];
}
static void send_scroll_wheel(void *context, void *event)
{
    [(__bridge NSResponder *)context scrollWheel:(__bridge NSEvent *)event];
}
static void send_mouse_dragged(void *context, void *event)
{
    [(__bridge NSResponder *)context mouseDragged:(__bridge NSEvent *)event];
}
static void send_right_mouse_down(void *context, void *event)
{
    [(__bridge NSResponder *)context rightMouseDown:(__bridge NSEvent *)event];
}
static void send_right_mouse_up(void *context, void *event)
{
    [(__bridge NSResponder *)context rightMouseUp:(__bridge NSEvent *)event];
}
static void send_right_mouse_dragged(void *context, void *event)
{
    [(__bridge NSResponder *)context rightMouseDragged:(__bridge NSEvent *)event];
}
static void send_other_mouse_down(void *context, void *event)
{
    [(__bridge NSResponder *)context otherMouseDown:(__bridge NSEvent *)event];
}
static void send_other_mouse_up(void *context, void *event)
{
    [(__bridge NSResponder *)context otherMouseUp:(__bridge NSEvent *)event];
}
static void send_other_mouse_dragged(void *context, void *event)
{
    [(__bridge NSResponder *)context otherMouseDragged:(__bridge NSEvent *)event];
}

static int resign_responder(void *context, void *responder)
{
    (void)context;
    return [(__bridge NSResponder *)responder resignFirstResponder];
}

static NSScreen *screen_for_window_frame(NSRect frame, BOOL nearestWhenOutside)
{
    NSArray *screens = [NSScreen screens];
    if (screens.count == 0)
        return nil;

    NSPoint center = NSMakePoint(frame.origin.x + frame.size.width / 2.0,
                                 frame.origin.y + frame.size.height / 2.0);
    NSScreen *bestIntersectionScreen = nil;
    NSScreen *nearestScreen = screens[0];
    double greatestIntersection = 0.0;
    double nearestDistance = DBL_MAX;
    for (NSScreen *candidate in screens) {
        NSRect candidateFrame = candidate.frame;
        double left = fmax(frame.origin.x, candidateFrame.origin.x);
        double bottom = fmax(frame.origin.y, candidateFrame.origin.y);
        double right = fmin(NSMaxX(frame), NSMaxX(candidateFrame));
        double top = fmin(NSMaxY(frame), NSMaxY(candidateFrame));
        double intersection = fmax(0.0, right - left) * fmax(0.0, top - bottom);
        if (intersection > greatestIntersection) {
            bestIntersectionScreen = candidate;
            greatestIntersection = intersection;
        }
        NSPoint screenCenter = NSMakePoint(
            candidateFrame.origin.x + candidateFrame.size.width / 2.0,
            candidateFrame.origin.y + candidateFrame.size.height / 2.0);
        double dx = center.x - screenCenter.x;
        double dy = center.y - screenCenter.y;
        double distance = dx * dx + dy * dy;
        if (distance < nearestDistance) {
            nearestScreen = candidate;
            nearestDistance = distance;
        }
    }
    return bestIntersectionScreen ?: (nearestWhenOutside ? nearestScreen : nil);
}

static NSRect constrain_window_frame(NSWindow *window, NSRect frame)
{
    if (window_state(window)->fullScreen)
        return frame;
    NSScreen *screen = screen_for_window_frame(frame, YES);
    if (screen == nil)
        return frame;
    NSRect visible = screen.visibleFrame;
    if (NSWidth(visible) <= 0.0 || NSHeight(visible) <= 0.0)
        visible = screen.frame;
    if (NSWidth(visible) <= 0.0 || NSHeight(visible) <= 0.0)
        return frame;

    double titlebar = pears_window_chrome_titlebar_height(window, frame.size.height);
    double accessibleHeight = fmin(fmax(titlebar, 22.0), frame.size.height);
    double accessibleWidth = fmin(fmax(NSWidth(frame) < 58.0 ? NSWidth(frame) : 58.0,
                                       22.0), NSWidth(frame));
    // Keep a useful strip of the titlebar on the selected display. This lets
    // users recover a partly off-screen window without forbidding large windows.
    double minimumX = NSMinX(visible) - NSWidth(frame) + accessibleWidth;
    double maximumX = NSMaxX(visible) - accessibleWidth;
    double minimumY = NSMinY(visible) - NSHeight(frame) + accessibleHeight;
    double maximumY = NSMaxY(visible) - accessibleHeight;
    frame.origin.x = fmax(minimumX, fmin(frame.origin.x, maximumX));
    frame.origin.y = fmax(minimumY, fmin(frame.origin.y, maximumY));
    return frame;
}

@implementation NSWindow

- (NSAppearance *)appearance
{
    return objc_getAssociatedObject(self, &pearsNSWindowAppearanceKey);
}

- (NSAppearance *)effectiveAppearance
{
    NSAppearance *explicitAppearance = self.appearance;
    if (explicitAppearance != nil)
        return explicitAppearance;
    // A view's effectiveAppearance inherits from its window when it has no
    // explicit appearance, so walking the content view here would recurse
    // between the window and its content-view root. Fall back to the current
    // application/system appearance instead.
    return [NSAppearance currentAppearance];
}

- (void)setAppearance:(NSAppearance *)appearance
{
    if (appearance != nil && ![appearance isKindOfClass:[NSAppearance class]])
        return;
    if (self.appearance == appearance)
        return;
    NSAppearance *oldEffective = self.effectiveAppearance;
    objc_setAssociatedObject(self, &pearsNSWindowAppearanceKey, appearance,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSAppearance *newEffective = self.effectiveAppearance;
    if (oldEffective != newEffective)
        [self effectiveAppearanceDidChange];
}

- (void)effectiveAppearanceDidChange
{
    NSView *root = self.contentView;
    if (root != nil)
        notify_view_appearance_change(root, [[NSMutableArray alloc] init]);
    NSString *notificationName = @"NSWindowDidChangeEffectiveAppearanceNotification";
    notify_window_delegate(self, notificationName,
                           sel_registerName("windowDidChangeEffectiveAppearance:"));
}

+ (NSRect)frameRectForContentRect:(NSRect)rect styleMask:(NSWindowStyleMask)styleMask
{
    // The active WindowServer bridge creates undecorated windows only.
    return styleMask == 0 || styleMask == NSWindowStyleMaskTitled ? rect : NSZeroRect;
}

+ (NSRect)contentRectForFrameRect:(NSRect)rect styleMask:(NSWindowStyleMask)styleMask
{
    // Keep unsupported decorated-style conversion explicit instead of guessing
    // titlebar and border metrics that the current server bridge does not use.
    return styleMask == 0 || styleMask == NSWindowStyleMaskTitled ? rect : NSZeroRect;
}

- (instancetype)initWithContentRect:(NSRect)rect
                          styleMask:(NSWindowStyleMask)style
                            backing:(NSBackingStoreType)backing
                              defer:(BOOL)defer
{
    self = [super init];
    if (self == nil)
        return nil;
    const NSWindowStyleMask supportedStyles = NSWindowStyleMaskTitled |
        NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable |
        NSWindowStyleMaskResizable | NSWindowStyleMaskUnifiedTitleAndToolbar |
        NSWindowStyleMaskFullSizeContentView;
    if ((style & ~supportedStyles) != 0 || backing != NSBackingStoreBuffered || defer)
        return nil;
    _styleMask = (unsigned char)style;
    window_state(self)->styleMask = style;
    int screenWidth = 0, screenHeight = 0;
    ws_conn *connection = pears_ws_shared_connection();
    if (!connection || ws_conn_screen(connection, &screenWidth, &screenHeight) != 0 ||
        screenWidth <= 0 || screenHeight <= 0)
        return nil;
    rect = constrain_window_frame(self, rect);
    PearsWindowRect serverRect;
    if (window_frame_to_server(rect, screenHeight, &serverRect) != 0)
        return nil;
    _screenHeight = screenHeight;
    _frame = rect;
    NSNumber *initialScreenNumber = [self.screen.deviceDescription
        objectForKey:@"NSScreenNumber"];
    if (initialScreenNumber != nil) {
        _previousScreenNumber = initialScreenNumber.longLongValue;
        double backingScale = self.screen.backingScaleFactor;
        window_state(self)->previousBackingScale =
            isfinite(backingScale) && backingScale > 0.0 ? backingScale : 1.0;
    }
    _previousFrameForScreenChange = rect;
    if (pears_window_create((PearsWindow *)&_window,
                            pears_ws_window_backend(), serverRect) != 0)
        return nil;
    pears_ws_transport_init((PearsWSTransport *)&_transport, connection);
    if (pears_surface_create((PearsSurface *)&_surface,
                             pears_ws_transport_ops(), &_transport,
                             _window.connection, _window.window,
                             (unsigned)rect.size.width, (unsigned)rect.size.height) != 0)
        { [self close]; return nil; }
    _eventToken = pears_window_register_events(_window.window, (__bridge void *)self);
    if (!_eventToken)
        { [self close]; return nil; }
    _title = @"";
    return self;
}

- (NSView *)contentView
{
    PearsNSWindowState *state = window_state(self);
    return state->toolbarContentHost != nil ? state->documentContentView : _contentView;
}

- (NSViewController *)contentViewController
{
    return window_state(self)->contentViewController;
}

- (void)setContentViewController:(NSViewController *)controller
{
    PearsNSWindowState *state = window_state(self);
    if (state->contentViewController == controller)
        return;
    NSViewController *replacement =
        [controller isKindOfClass:[NSViewController class]] ? controller : nil;
    NSView *replacementView = replacement.view;
    state->contentViewController = replacement;
    [self setContentView:replacementView];
}

// Internal bridge for WindowServer features that need the live server-owned
// identifier without exposing backend state in the public NSWindow header.
- (uint32_t)pearsWindowServerIdentifier { return _window.window; }

- (void)pearsToolbarDidChange
{
    PearsNSWindowState *state = window_state(self);
    NSView *documentView = state->toolbarContentHost != nil ?
        state->documentContentView : _contentView;
    if (_toolbar == nil) {
        if (state->toolbarContentHost != nil) {
            NSView *host = state->toolbarContentHost;
            NSView *toolbarView = host.subviews.lastObject;
            [toolbarView removeFromSuperview];
            [documentView removeFromSuperview];
            documentView.nextResponder = self;
            state->documentContentView = nil;
            state->toolbarContentHost = nil;
            _contentView = documentView;
        }
        if (_contentView != nil)
            [_contentView setFrame:(NSRect){NSZeroPoint, _frame.size}];
        return;
    }

    NSView *host = state->toolbarContentHost;
    if (host == nil) {
        host = [[NSView alloc] initWithFrame:(NSRect){NSZeroPoint, _frame.size}];
        state->toolbarContentHost = host;
        state->documentContentView = documentView;
    }
    if (_contentView != host)
        _contentView = host;
    host.nextResponder = self;

    NSView *toolbarView = [_toolbar pearsToolbarView];
    if (documentView != nil && documentView.superview != host)
        [host addSubview:documentView];
    if (toolbarView.superview != host)
        [host addSubview:toolbarView];

    double titlebarHeight =
        pears_window_chrome_titlebar_height(self, _frame.size.height);
    if ((self.styleMask & NSWindowStyleMaskFullSizeContentView) != 0)
        titlebarHeight = 0.0;
    double availableHeight = fmax(0.0, _frame.size.height - titlebarHeight);
    double toolbarHeight = fmin(availableHeight, [_toolbar pearsToolbarHeight]);
    double documentHeight = fmax(0.0, availableHeight - toolbarHeight);
    [host setFrame:(NSRect){NSZeroPoint, _frame.size}];
    [documentView setFrame:NSMakeRect(0.0, 0.0, _frame.size.width, documentHeight)];
    documentView.nextResponder = host;
    toolbarView.frame = NSMakeRect(0.0, documentHeight, _frame.size.width,
                                   toolbarHeight);
    toolbarView.nextResponder = host;
    [_toolbar pearsSetAvailableWidth:_frame.size.width];
    [self display];
}
- (NSWindowStyleMask)styleMask { return window_state(self)->styleMask; }
- (NSRect)frame { return _frame; }
- (NSSize)minSize { return window_state(self)->minimumSize; }
- (void)setMinSize:(NSSize)size
{
    if (!isfinite(size.width) || !isfinite(size.height) ||
        size.width < 0.0 || size.height < 0.0)
        return;
    PearsNSWindowState *state = window_state(self);
    state->minimumSize.width = fmin(size.width, state->maximumSize.width);
    state->minimumSize.height = fmin(size.height, state->maximumSize.height);
    [self setFrame:_frame display:YES];
}
- (NSSize)maxSize { return window_state(self)->maximumSize; }
- (void)setMaxSize:(NSSize)size
{
    if (!isfinite(size.width) || !isfinite(size.height) ||
        size.width <= 0.0 || size.height <= 0.0)
        return;
    PearsNSWindowState *state = window_state(self);
    state->maximumSize.width = fmax(size.width, state->minimumSize.width);
    state->maximumSize.height = fmax(size.height, state->minimumSize.height);
    [self setFrame:_frame display:YES];
}
- (NSSize)aspectRatio { return window_state(self)->contentAspectRatio; }
- (void)setAspectRatio:(NSSize)ratio
{
    if (!isfinite(ratio.width) || !isfinite(ratio.height) ||
        ratio.width < 0.0 || ratio.height < 0.0 ||
        ((ratio.width == 0.0) != (ratio.height == 0.0)))
        return;
    window_state(self)->contentAspectRatio = ratio;
    [self setFrame:_frame display:YES];
}
- (NSInteger)level { return _level; }
- (void)setLevel:(NSInteger)level
{
    NSInteger bounded = level < INT_MIN ? INT_MIN : level > INT_MAX ? INT_MAX : level;
    if (_level == bounded)
        return;
    if (_window.window != 0 &&
        set_server_window_level(_window.window, (int)bounded) != 0)
        return;
    _level = (int)bounded;
    if (_window.window != 0) {
        for (NSWindow *sheet = self.attachedSheet; sheet != nil;
             sheet = sheet.attachedSheet)
            [sheet setLevel:bounded];
    }
}
- (NSString *)representedFilename { return window_state(self)->representedFilename; }
- (void)setRepresentedFilename:(NSString *)filename
{
    window_state(self)->representedFilename =
        [filename isKindOfClass:[NSString class]] ? [filename copy] : nil;
}
- (BOOL)isDocumentEdited { return _wFlags.docEdited != 0; }
- (void)setDocumentEdited:(BOOL)edited
{
    edited = edited != NO;
    if ((_wFlags.docEdited != 0) == edited)
        return;
    _wFlags.docEdited = edited ? 1 : 0;
    [self display];
}
- (NSToolbar *)toolbar { return _toolbar; }
- (void)setToolbar:(NSToolbar *)toolbar
{
    if (_toolbar == toolbar)
        return;
    if (toolbar != nil) {
        NSView *previousToolbarView = [_toolbar pearsToolbarView];
        [previousToolbarView removeFromSuperview];
    }
    [_toolbar pearsSetLogicalWindow:nil];
    _toolbar = toolbar;
    [_toolbar pearsSetLogicalWindow:self];
    [_toolbar pearsSetAvailableWidth:_contentView == nil ? _frame.size.width :
        NSWidth(_contentView.frame)];
    [self pearsToolbarDidChange];
}
- (NSWindowCollectionBehavior)collectionBehavior
{
    return window_state(self)->collectionBehavior;
}
- (void)setCollectionBehavior:(NSWindowCollectionBehavior)behavior
{
    const NSWindowCollectionBehavior known = NSWindowCollectionBehaviorCanJoinAllSpaces |
        NSWindowCollectionBehaviorMoveToActiveSpace | NSWindowCollectionBehaviorManaged |
        NSWindowCollectionBehaviorTransient | NSWindowCollectionBehaviorStationary |
        NSWindowCollectionBehaviorParticipatesInCycle |
        NSWindowCollectionBehaviorIgnoresCycle |
        NSWindowCollectionBehaviorFullScreenPrimary |
        NSWindowCollectionBehaviorFullScreenAuxiliary |
        NSWindowCollectionBehaviorFullScreenNone;
    behavior &= known;
    // Full-screen participation is a single policy. Prefer the last explicit
    // policy bit when callers provide an invalid combination.
    NSWindowCollectionBehavior fullScreen = behavior &
        (NSWindowCollectionBehaviorFullScreenPrimary |
         NSWindowCollectionBehaviorFullScreenAuxiliary |
         NSWindowCollectionBehaviorFullScreenNone);
    if (fullScreen != 0 && (fullScreen & (fullScreen - 1)) != 0) {
        if (fullScreen & NSWindowCollectionBehaviorFullScreenNone)
            behavior &= ~(NSWindowCollectionBehaviorFullScreenPrimary |
                          NSWindowCollectionBehaviorFullScreenAuxiliary);
        else
            behavior &= ~NSWindowCollectionBehaviorFullScreenAuxiliary;
    }
    window_state(self)->collectionBehavior = behavior;
}
- (NSScreen *)screen { return screen_for_window_frame(_frame, YES); }
- (NSScreen *)deepestScreen { return screen_for_window_frame(_frame, NO); }
- (void)setFrame:(NSRect)frame display:(BOOL)display
{
    PearsNSWindowState *state = window_state(self);
    if (!isfinite(frame.origin.x) || !isfinite(frame.origin.y) ||
        !isfinite(frame.size.width) || !isfinite(frame.size.height))
        return;
    frame.size.width = fmin(state->maximumSize.width,
                            fmax(state->minimumSize.width, frame.size.width));
    frame.size.height = fmin(state->maximumSize.height,
                             fmax(state->minimumSize.height, frame.size.height));
    NSSize ratio = state->contentAspectRatio;
    if (ratio.width > 0.0 && ratio.height > 0.0) {
        double target = ratio.width / ratio.height;
        double widthFromHeight = frame.size.height * target;
        double heightFromWidth = frame.size.width / target;
        if (fabs(widthFromHeight - frame.size.width) <=
            fabs(heightFromWidth - frame.size.height))
            frame.size.width = fmin(state->maximumSize.width,
                fmax(state->minimumSize.width, widthFromHeight));
        else
            frame.size.height = fmin(state->maximumSize.height,
                fmax(state->minimumSize.height, heightFromWidth));
    }
    frame = constrain_window_frame(self, frame);
    if (!_window.window || frame.size.width <= 0 || frame.size.height <= 0 ||
        frame.size.width > INT_MAX || frame.size.height > INT_MAX ||
        trunc(frame.size.width) != frame.size.width || trunc(frame.size.height) != frame.size.height)
        return;
    BOOL moved = _frame.origin.x != frame.origin.x || _frame.origin.y != frame.origin.y;
    int latestScreenHeight = current_server_screen_height();
    if (latestScreenHeight > 0)
        _screenHeight = latestScreenHeight;
    PearsWindowRect serverRect;
    if (window_frame_to_server(frame, _screenHeight, &serverRect) != 0)
        return;
    PearsWindowRect oldServerRect;
    if (window_frame_to_server(_frame, _screenHeight, &oldServerRect) != 0)
        return;
    if (moved)
        notify_window_delegate(self, NSWindowWillMoveNotification,
                               @selector(windowWillMove:));
    if (pears_window_set_frame((PearsWindow *)&_window, serverRect) != 0)
        return;
    if (pears_surface_resize((PearsSurface *)&_surface,
                             (unsigned)frame.size.width, (unsigned)frame.size.height) != 0) {
        // Keep the old backing and restore geometry if replacement allocation failed.
        (void)pears_window_set_frame((PearsWindow *)&_window, oldServerRect);
        return;
    }
    BOOL resized = _frame.size.width != frame.size.width ||
        _frame.size.height != frame.size.height;
    _frame = frame;
    if (_frameSaveName.length != 0)
        [self saveFrameUsingName:_frameSaveName];
    if (_contentView)
        [_contentView setFrame:(NSRect){NSZeroPoint, frame.size}];
    if (_toolbar != nil)
        [self pearsToolbarDidChange];
    if (moved) {
        _previousFrameForScreenChange = frame;
        notify_window_delegate(self, NSWindowDidMoveNotification,
                               @selector(windowDidMove:));
    }
    [self pearsUpdateScreenChange];
    if (display)
        [self display];
    if (resized)
        [self pearsPostDidResizeNotification];
}
- (void)setFrame:(NSRect)frame display:(BOOL)display animate:(BOOL)animate
{
    static const NSTimeInterval duration = 0.20;
    NSTimer *oldTimer = objc_getAssociatedObject(self, &pearsNSWindowAnimationTimerKey);
    [oldTimer invalidate];
    objc_setAssociatedObject(self, &pearsNSWindowAnimationTimerKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (!animate || NSEqualRects(_frame, frame)) {
        objc_setAssociatedObject(self, &pearsNSWindowAnimationKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [self setFrame:frame display:display];
        return;
    }
    NSValue *start = [NSValue valueWithBytes:&_frame objCType:@encode(NSRect)];
    NSValue *target = [NSValue valueWithBytes:&frame objCType:@encode(NSRect)];
    objc_setAssociatedObject(self, &pearsNSWindowAnimationStartKey, start,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &pearsNSWindowAnimationTargetKey, target,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &pearsNSWindowAnimationDisplayKey, @(display),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &pearsNSWindowAnimationStartDateKey, [NSDate date],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSAnimation *animation = [[NSAnimation alloc] initWithDuration:duration
                                                    animationCurve:NSAnimationEaseInOut];
    animation.animationBlockingMode = NSAnimationNonblocking;
    animation.frameRate = 60.0;
    [animation startAnimation];
    objc_setAssociatedObject(self, &pearsNSWindowAnimationKey, animation,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSTimer *timer = [NSTimer timerWithTimeInterval:1.0 / 60.0 repeats:YES
        block:^(NSTimer *firedTimer) {
            (void)firedTimer;
            NSDate *begin = objc_getAssociatedObject(self,
                &pearsNSWindowAnimationStartDateKey);
            NSValue *fromValue = objc_getAssociatedObject(self,
                &pearsNSWindowAnimationStartKey);
            NSValue *toValue = objc_getAssociatedObject(self,
                &pearsNSWindowAnimationTargetKey);
            if (begin == nil || fromValue == nil || toValue == nil)
                return;
            NSRect from = NSZeroRect, to = NSZeroRect;
            [fromValue getValue:&from];
            [toValue getValue:&to];
            double progress = fmin(1.0, fmax(0.0,
                -begin.timeIntervalSinceNow / duration));
            double eased = progress * progress * (3.0 - 2.0 * progress);
            NSRect current = NSMakeRect(
                from.origin.x + (to.origin.x - from.origin.x) * eased,
                from.origin.y + (to.origin.y - from.origin.y) * eased,
                from.size.width + (to.size.width - from.size.width) * eased,
                from.size.height + (to.size.height - from.size.height) * eased);
            BOOL shouldDisplay = [objc_getAssociatedObject(self,
                &pearsNSWindowAnimationDisplayKey) boolValue];
            if (progress >= 1.0) {
                NSTimer *active = objc_getAssociatedObject(self,
                    &pearsNSWindowAnimationTimerKey);
                [active invalidate];
                objc_setAssociatedObject(self, &pearsNSWindowAnimationTimerKey, nil,
                                         OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                objc_setAssociatedObject(self, &pearsNSWindowAnimationKey, nil,
                                         OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                [self setFrame:to display:shouldDisplay];
            } else {
                [self setFrame:current display:shouldDisplay];
            }
        }];
    objc_setAssociatedObject(self, &pearsNSWindowAnimationTimerKey, timer,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [[NSRunLoop currentRunLoop] addTimer:timer forMode:NSRunLoopCommonModes];
}

- (void)pearsPostDidResizeNotification
{
    notify_window_delegate(self, NSWindowDidResizeNotification,
                           @selector(windowDidResize:));
}
- (void)pearsUpdateScreenChange
{
    NSScreen *currentScreen = self.screen;
    NSNumber *screenNumber = [currentScreen.deviceDescription
        objectForKey:@"NSScreenNumber"];
    if (screenNumber == nil)
        return;
    long long number = screenNumber.longLongValue;
    double backingScale = currentScreen.backingScaleFactor;
    if (!isfinite(backingScale) || backingScale <= 0.0)
        backingScale = 1.0;
    if (_previousScreenNumber == 0) {
        _previousScreenNumber = number;
        window_state(self)->previousBackingScale = backingScale;
        _previousFrameForScreenChange = _frame;
        return;
    }
    BOOL screenChanged = _previousScreenNumber != number;
    BOOL backingChanged =
        window_state(self)->previousBackingScale > 0.0 &&
        fabs(window_state(self)->previousBackingScale - backingScale) > 1e-9;
    if (!screenChanged && !backingChanged)
        return;
    _previousScreenNumber = number;
    window_state(self)->previousBackingScale = backingScale;
    _previousFrameForScreenChange = _frame;
    if (screenChanged)
        notify_window_delegate(self, NSWindowDidChangeScreenNotification,
                               @selector(windowDidChangeScreen:));
    if (backingChanged) {
        NSString *notification =
            @"NSWindowDidChangeBackingPropertiesNotification";
        notify_window_delegate(self, notification,
                               sel_registerName("windowDidChangeBackingProperties:"));
        [self display];
    }
}
- (void)setContentSize:(NSSize)size
{
    NSRect contentRect = [[self class] contentRectForFrameRect:_frame
                                                     styleMask:self.styleMask];
    contentRect.size = size;
    NSRect frameRect = [[self class] frameRectForContentRect:contentRect
                                                   styleMask:self.styleMask];
    [self setFrame:frameRect display:YES];
}
- (void)setFrameOrigin:(NSPoint)origin
{
    if (_frame.origin.x == origin.x && _frame.origin.y == origin.y)
        return;
    NSRect frame = _frame;
    frame.origin = origin;
    [self setFrame:frame display:NO];
}
- (void)setFrameTopLeftPoint:(NSPoint)point
{
    if (!isfinite(point.x) || !isfinite(point.y))
        return;
    NSRect frame = _frame;
    frame.origin.x = point.x;
    frame.origin.y = point.y - frame.size.height;
    [self setFrame:frame display:NO];
}
- (void)center
{
    NSScreen *targetScreen = self.screen ?: [NSScreen mainScreen];
    if (targetScreen == nil)
        return;
    NSRect visible = targetScreen.visibleFrame;
    if (!isfinite(visible.origin.x) || !isfinite(visible.origin.y) ||
        !isfinite(visible.size.width) || !isfinite(visible.size.height) ||
        visible.size.width <= 0.0 || visible.size.height <= 0.0)
        visible = targetScreen.frame;
    if (visible.size.width <= 0.0 || visible.size.height <= 0.0)
        return;
    NSPoint origin = NSMakePoint(NSMidX(visible) - _frame.size.width * 0.5,
                                 NSMidY(visible) - _frame.size.height * 0.5);
    [self setFrameOrigin:origin];
}
- (NSString *)frameAutosaveName { return _frameSaveName; }
- (BOOL)setFrameAutosaveName:(NSString *)name
{
    NSString *replacement = [name isKindOfClass:[NSString class]] ? [name copy] : nil;
    if ([_frameSaveName isEqualToString:replacement])
        return YES;
    _frameSaveName = replacement;
    if (replacement.length == 0)
        return YES;
    BOOL restored = [self setFrameUsingName:replacement];
    if (!restored)
        [self saveFrameUsingName:replacement];
    return YES;
}
- (void)saveFrameUsingName:(NSString *)name
{
    NSString *key = frame_defaults_key(name);
    if (key == nil)
        return;
    [NSUserDefaults.standardUserDefaults setObject:self.stringWithSavedFrame forKey:key];
}
- (NSString *)stringWithSavedFrame
{
    return [NSString stringWithFormat:@"{{%.17g, %.17g}, {%.17g, %.17g}}",
        _frame.origin.x, _frame.origin.y, _frame.size.width, _frame.size.height];
}
- (BOOL)setFrameUsingName:(NSString *)name
{
    NSString *key = frame_defaults_key(name);
    NSString *savedFrame = key == nil ? nil :
        [NSUserDefaults.standardUserDefaults stringForKey:key];
    if (savedFrame == nil)
        return NO;
    [self setFrameFromString:savedFrame];
    return YES;
}
- (BOOL)frameFromName:(NSString *)name
{
    NSString *key = frame_defaults_key(name);
    NSString *savedFrame = key == nil ? nil :
        [NSUserDefaults.standardUserDefaults stringForKey:key];
    if (savedFrame == nil)
        return NO;
    NSRect before = _frame;
    [self setFrameFromString:savedFrame];
    return before.origin.x != _frame.origin.x || before.origin.y != _frame.origin.y ||
        before.size.width != _frame.size.width || before.size.height != _frame.size.height;
}
- (void)setFrameFromString:(NSString *)string
{
    if (string == nil)
        return;
    double x, y, width, height;
    char trailing;
    if (sscanf(string.UTF8String, " {{%lf, %lf}, {%lf, %lf}} %c",
               &x, &y, &width, &height, &trailing) != 4 ||
        !isfinite(x) || !isfinite(y) || !isfinite(width) || !isfinite(height) ||
        width <= 0.0 || height <= 0.0)
        return;
    [self setFrame:NSMakeRect(x, y, width, height) display:NO];
}
- (NSPoint)convertPointToScreen:(NSPoint)point
{
    PearsWindowPoint converted;
    if (pears_window_point_to_screen(
            (PearsWindowRect){_frame.origin.x, _frame.origin.y,
                              _frame.size.width, _frame.size.height},
            (PearsWindowPoint){point.x, point.y}, &converted) != 0)
        return point;
    return NSMakePoint(converted.x, converted.y);
}
- (NSPoint)convertPointFromScreen:(NSPoint)point
{
    PearsWindowPoint converted;
    if (pears_window_point_from_screen(
            (PearsWindowRect){_frame.origin.x, _frame.origin.y,
                              _frame.size.width, _frame.size.height},
            (PearsWindowPoint){point.x, point.y}, &converted) != 0)
        return point;
    return NSMakePoint(converted.x, converted.y);
}
- (NSRect)convertRectToScreen:(NSRect)rect
{
    PearsWindowRect converted;
    if (pears_window_rect_to_screen(
            (PearsWindowRect){_frame.origin.x, _frame.origin.y,
                              _frame.size.width, _frame.size.height},
            (PearsWindowRect){rect.origin.x, rect.origin.y,
                              rect.size.width, rect.size.height}, &converted) != 0)
        return rect;
    return NSMakeRect(converted.x, converted.y, converted.width, converted.height);
}
- (NSRect)convertRectFromScreen:(NSRect)rect
{
    PearsWindowRect converted;
    if (pears_window_rect_from_screen(
            (PearsWindowRect){_frame.origin.x, _frame.origin.y,
                              _frame.size.width, _frame.size.height},
            (PearsWindowRect){rect.origin.x, rect.origin.y,
                              rect.size.width, rect.size.height}, &converted) != 0)
        return rect;
    return NSMakeRect(converted.x, converted.y, converted.width, converted.height);
}
- (NSString *)title { return _title; }
- (void)setTitle:(NSString *)title
{
    NSString *replacement = [title copy] ?: @"";
    if ([_title isEqualToString:replacement])
        return;
    _title = replacement;
    [self display];
}
- (NSWindowTitleVisibility)titleVisibility
{
    return window_state(self)->titleVisibility;
}
- (void)setTitleVisibility:(NSWindowTitleVisibility)value
{
    if (value != NSWindowTitleVisible && value != NSWindowTitleHidden &&
        value != NSWindowTitleHiddenWhenActive)
        value = NSWindowTitleVisible;
    if (window_state(self)->titleVisibility == value)
        return;
    window_state(self)->titleVisibility = value;
    if (_toolbar != nil)
        [self pearsToolbarDidChange];
    [self display];
}
- (BOOL)titlebarAppearsTransparent
{
    return window_state(self)->titlebarAppearsTransparent;
}
- (void)setTitlebarAppearsTransparent:(BOOL)value
{
    value = value != NO;
    if (window_state(self)->titlebarAppearsTransparent == value)
        return;
    window_state(self)->titlebarAppearsTransparent = value;
    if (_toolbar != nil)
        [self pearsToolbarDidChange];
    [self display];
}
- (BOOL)isZoomed { return window_state(self)->zoomed; }
- (id)delegate { return _delegate; }
- (void)setDelegate:(id)delegate { _delegate = delegate; }
- (BOOL)isMovable
{
    NSNumber *movable = objc_getAssociatedObject(self, &pearsNSWindowMovableKey);
    return movable == nil || movable.boolValue;
}
- (void)setMovable:(BOOL)movable
{
    objc_setAssociatedObject(self, &pearsNSWindowMovableKey, @(movable),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)setContentView:(NSView *)view
{
    PearsNSWindowState *state = window_state(self);
    // Invalidate the derived traversal order when its root changes. Explicit
    // key-view links remain untouched and continue to take precedence.
    state->automaticKeyViewLoop = nil;
    NSView *previous = state->toolbarContentHost != nil ?
        state->documentContentView : _contentView;
    if (previous == view)
        return;
    // Keep the old root alive while its clients receive both halves of the
    // window transition. The new root receives the corresponding callbacks
    // around its ownership change below.
    __attribute__((objc_precise_lifetime)) NSView *keepPreviousAlive = previous;
    if (previous != nil && state->toolbarContentHost == nil)
        [previous pearsNotifyWindowTransition:nil willMove:YES];
    // Do not leave focus or an in-progress mouse gesture aimed at a view
    // that is about to stop belonging to this window.
    NSResponder *firstResponder = _firstResponder;
    if (previous != nil && [firstResponder isKindOfClass:[NSView class]]) {
        NSView *responderView = (NSView *)firstResponder;
        for (NSView *ancestor = responderView; ancestor != nil; ancestor = ancestor.superview) {
            if (ancestor == previous) {
                (void)[self makeFirstResponder:self];
                break;
            }
        }
    }
    for (NSUInteger index = 0; index < sizeof(_mouseDownViews) / sizeof(_mouseDownViews[0]); index++)
        _mouseDownViews[index] = nil;
    // A view tree can belong to only one window. Removing it from its old
    // window first also releases that window's strong content-view reference.
    NSWindow *owner = view.window;
    if (owner != nil && owner != self)
        [owner setContentView:nil];
    if (previous.nextResponder == self ||
        (state->toolbarContentHost != nil &&
         previous.nextResponder == state->toolbarContentHost))
        previous.nextResponder = nil;
    // A content view is the root of this window's view tree. Detach it from
    // any former parent before making the window its responder successor.
    if (view.superview)
        [view removeFromSuperview];
    if (_toolbar != nil) {
        // The toolbar host's add/removeSubview operations perform the view
        // subtree callbacks as they attach the new document root.
        if (previous != nil && previous.superview != nil)
            [previous removeFromSuperview];
        else if (previous != nil) {
            [previous pearsNotifyWindowTransition:nil willMove:YES];
            [previous pearsNotifyWindowTransition:nil willMove:NO];
        }
        state->documentContentView = view;
        [self pearsToolbarDidChange];
    } else {
        if (previous != nil)
            previous.nextResponder = nil;
        if (view != nil)
            [view pearsNotifyWindowTransition:self willMove:YES];
        _contentView = view;
        view.nextResponder = view ? self : nil;
        if (previous != nil)
            [previous pearsNotifyWindowTransition:nil willMove:NO];
        if (view != nil)
            [view pearsNotifyWindowTransition:self willMove:NO];
    }
    (void)keepPreviousAlive;
}
- (BOOL)isVisible { return _window.visible != 0; }
- (BOOL)isKeyWindow { return _wFlags.isKeyWindow != 0; }
- (BOOL)isMainWindow { return _wFlags.isMainWindow != 0; }
- (BOOL)canBecomeKeyWindow
{
    return [self pearsCanBecomeKeyWindowWithLiveWindow:_window.window != 0];
}

- (BOOL)pearsCanBecomeKeyWindowWithLiveWindow:(BOOL)liveWindow
{
    if (!liveWindow)
        return NO;
    // Tahoe asks each containing window whether the child may become key.
    // Query the relationship dynamically because NSWindow's child-window API
    // is implemented by other AppKit layers not present in this subset.
    SEL parentWindowSelector = sel_registerName("parentWindow");
    SEL childAdmissionSelector = sel_registerName("childWindowCanBecomeKey:");
    NSWindow *child = self;
    NSWindow *parent = [child respondsToSelector:parentWindowSelector] ?
        ((id (*)(id, SEL))objc_msgSend)(child, parentWindowSelector) : nil;
    NSUInteger traversed = 0;
    while (parent != nil) {
        if (parent == child || ++traversed > 1024)
            return NO;
        if (![parent respondsToSelector:childAdmissionSelector] ||
            !((BOOL (*)(id, SEL, id))objc_msgSend)(parent,
                                                   childAdmissionSelector, child))
            return NO;
        child = parent;
        parent = [child respondsToSelector:parentWindowSelector] ?
            ((id (*)(id, SEL))objc_msgSend)(child, parentWindowSelector) : nil;
    }
    return YES;
}
- (BOOL)canBecomeMainWindow { return _window.window != 0; }
- (NSWindow *)parentWindow { return nil; }
- (BOOL)childWindowCanBecomeKey:(NSWindow *)child
{
    (void)child;
    return YES;
}
- (void)pearsSetKeyWindowFlag:(BOOL)key { _wFlags.isKeyWindow = key ? 1 : 0; }
- (void)pearsSetMainWindowFlag:(BOOL)main { _wFlags.isMainWindow = main ? 1 : 0; }
- (void)makeKeyWindow
{
    PearsNSWindowState *state = window_state(self);
    if (state->changingKeyWindow || self.isKeyWindow || !self.isVisible ||
        ![self canBecomeKeyWindow] ||
        pears_transport_set_key(pears_ws_transport_ops(), &_transport,
                                _window.connection, _window.window) != 0)
        return;
    state->changingKeyWindow = YES;
    @try {
        if (NSApp != nil)
            [NSApp pearsWindowDidBecomeKey:self];
        else
            _wFlags.isKeyWindow = 1;
        [self display];
    } @finally {
        state->changingKeyWindow = NO;
    }
}
- (void)resignKeyWindow
{
    PearsNSWindowState *state = window_state(self);
    if (state->changingKeyWindow || !self.isKeyWindow)
        return;
    state->changingKeyWindow = YES;
    @try {
        if (NSApp != nil)
            [NSApp pearsWindowDidResignKey:self];
        else
            _wFlags.isKeyWindow = 0;
        [self display];
    } @finally {
        state->changingKeyWindow = NO;
    }
}
- (void)pearsHandleServerFocusGained
{
    PearsNSWindowState *state = window_state(self);
    if (state->changingKeyWindow || !self.isVisible ||
        ![self canBecomeKeyWindow])
        return;
    state->changingKeyWindow = YES;
    @try {
        if (NSApp != nil &&
            [NSApp respondsToSelector:@selector(pearsWindowDidBecomeKey:)])
            [NSApp pearsWindowDidBecomeKey:self];
        else
            _wFlags.isKeyWindow = 1;
        [self display];
    } @finally {
        state->changingKeyWindow = NO;
    }
    if (!self.isMainWindow && [self canBecomeMainWindow]) {
        if (NSApp != nil &&
            [NSApp respondsToSelector:@selector(pearsWindowDidBecomeMain:)])
            [NSApp pearsWindowDidBecomeMain:self];
        else
            _wFlags.isMainWindow = 1;
    }
}
- (void)pearsHandleServerFocusLost
{
    PearsNSWindowState *state = window_state(self);
    if (state->changingKeyWindow)
        return;
    state->changingKeyWindow = YES;
    @try {
        if (NSApp != nil &&
            [NSApp respondsToSelector:@selector(pearsWindowDidResignKeyExternally:)])
            [NSApp pearsWindowDidResignKeyExternally:self];
        else
            _wFlags.isKeyWindow = 0;
    } @finally {
        state->changingKeyWindow = NO;
    }
    _wFlags.isKeyWindow = 0;
    [self display];
}
- (void)makeMainWindow
{
    PearsNSWindowState *state = window_state(self);
    if (state->changingMainWindow || self.isMainWindow ||
        ![self canBecomeMainWindow])
        return;
    state->changingMainWindow = YES;
    @try {
        if (NSApp != nil)
            [NSApp pearsWindowDidBecomeMain:self];
        else
            _wFlags.isMainWindow = 1;
    } @finally {
        state->changingMainWindow = NO;
    }
}
- (void)resignMainWindow
{
    PearsNSWindowState *state = window_state(self);
    if (state->changingMainWindow || !self.isMainWindow)
        return;
    state->changingMainWindow = YES;
    @try {
        if (NSApp != nil)
            [NSApp pearsWindowDidResignMain:self];
        else
            _wFlags.isMainWindow = 0;
    } @finally {
        state->changingMainWindow = NO;
    }
}
- (NSPoint)pearsLocationFromServer:(NSPoint)point
{
    return NSMakePoint(point.x, pears_event_window_y(_frame.size.height, (int)point.y));
}
- (void)sendEvent:(NSEvent *)event
{
    if (event == nil)
        return;
    PearsNSWindowState *state = window_state(self);
    BOOL inTitlebar = event.locationInWindow.y >= _frame.size.height -
        pears_window_chrome_titlebar_height(self, _frame.size.height);
    if (event.type == NSEventTypeLeftMouseDown && inTitlebar &&
        pears_window_chrome_button_at_point(self, event.locationInWindow) < 0) {
        if (event.clickCount == 2) {
            state->draggingTitlebar = NO;
            NSString *action = [NSUserDefaults.standardUserDefaults
                stringForKey:@"AppleActionOnDoubleClick"];
            if ([action isEqualToString:@"Minimize"])
                [self performMiniaturize:nil];
            else if ([action isEqualToString:@"Maximize"])
                [self performZoom:nil];
            else if ([action isEqualToString:@"None"])
                return;
            else
                [self performZoom:nil];
            return;
        }
        state->draggingTitlebar = self.isMovable;
        if (state->draggingTitlebar)
            return;
    }
    if (event.type == NSEventTypeLeftMouseDragged && state->draggingTitlebar) {
        NSPoint origin = _frame.origin;
        origin.x += event.deltaX;
        origin.y += event.deltaY;
        if (isfinite(origin.x) && isfinite(origin.y))
            [self setFrameOrigin:origin];
        return;
    }
    if (event.type == NSEventTypeLeftMouseUp && state->draggingTitlebar) {
        state->draggingTitlebar = NO;
        return;
    }
    if (event.type == NSEventTypeLeftMouseDown) {
        int button = pears_window_chrome_button_at_point(self,
                                                         event.locationInWindow);
        // A click delivered to inactive chrome activates the window first;
        // do not let the same click also close, minimize, or zoom it.
        if (button >= 0 && !self.isKeyWindow) {
            state->hoveredChromeButton = button;
            state->pressedChromeButton = -1;
            [self makeKeyAndOrderFront:nil];
            [self display];
            return;
        }
        BOOL redraw = state->hoveredChromeButton != button ||
            (button >= 0 && state->pressedChromeButton != button);
        state->hoveredChromeButton = button;
        if (button >= 0)
            state->pressedChromeButton = button;
        if (redraw)
            [self display];
        if (button >= 0)
            return;
    }
    if (event.type == NSEventTypeLeftMouseUp &&
        state->pressedChromeButton >= 0) {
        int pressed = state->pressedChromeButton;
        int hovered = pears_window_chrome_button_at_point(self,
                                                           event.locationInWindow);
        BOOL redraw = state->hoveredChromeButton != hovered ||
                      state->pressedChromeButton != -1;
        state->hoveredChromeButton = hovered;
        state->pressedChromeButton = -1;
        if (redraw)
            [self display];
        if (hovered == pressed) {
            if (pressed == 0 && (self.styleMask & NSWindowStyleMaskClosable) != 0)
                [self performClose:nil];
            else if (pressed == 1 &&
                     (self.styleMask & NSWindowStyleMaskMiniaturizable) != 0)
                [self performMiniaturize:nil];
            else if (pressed == 2 &&
                     (self.styleMask & NSWindowStyleMaskResizable) != 0)
                [self performZoom:nil];
        }
        return;
    }
    if (event.type == NSEventTypeMouseMoved ||
        event.type == NSEventTypeMouseEntered ||
        event.type == NSEventTypeMouseExited ||
        event.type == NSEventTypeLeftMouseDragged ||
        event.type == NSEventTypeLeftMouseUp) {
        int hovered = event.type == NSEventTypeMouseExited ? -1 :
            pears_window_chrome_button_at_point(self, event.locationInWindow);
        if (state->hoveredChromeButton != hovered) {
            state->hoveredChromeButton = hovered;
            [self display];
        }
    }
    if (event.type == NSEventTypeLeftMouseDragged &&
        state->pressedChromeButton >= 0) {
        return;
    }
    const PearsKeyCallbacks callbacks = {
        .key_down = send_key_down, .key_up = send_key_up,
        .flags_changed = send_flags_changed
    };
    const PearsMouseCallbacks mouseCallbacks = {
        .mouse_moved = send_mouse_moved, .scroll_wheel = send_scroll_wheel,
        .mouse_dragged = send_mouse_dragged,
        .mouse_down = send_mouse_down,
        .mouse_up = send_mouse_up, .right_mouse_down = send_right_mouse_down,
        .right_mouse_up = send_right_mouse_up, .right_mouse_dragged = send_right_mouse_dragged,
        .other_mouse_down = send_other_mouse_down, .other_mouse_up = send_other_mouse_up,
        .other_mouse_dragged = send_other_mouse_dragged
    };
    NSResponder *target = [self pearsKeyEventResponder];
    (void)pears_dispatch_key(event.type, (__bridge void *)target, (__bridge void *)event, &callbacks);
    NSResponder *mouseTarget = _contentView ?: self;
    BOOL mouseDown = event.type == NSEventTypeLeftMouseDown ||
        event.type == NSEventTypeRightMouseDown || event.type == NSEventTypeOtherMouseDown;
    BOOL mouseUp = event.type == NSEventTypeLeftMouseUp ||
        event.type == NSEventTypeRightMouseUp || event.type == NSEventTypeOtherMouseUp;
    BOOL mouseDrag = event.type == NSEventTypeLeftMouseDragged ||
        event.type == NSEventTypeRightMouseDragged || event.type == NSEventTypeOtherMouseDragged;
    if (mouseDown || mouseUp || mouseDrag || event.type == NSEventTypeMouseMoved)
        [_contentView pearsUpdateTrackingRectsForEvent:event];
    if (mouseDown || event.type == NSEventTypeMouseMoved ||
        event.type == NSEventTypeScrollWheel) {
        NSView *hit = [_contentView hitTest:event.locationInWindow];
        if (hit) {
            mouseTarget = hit;
            // Mouse-down establishes keyboard focus on the deepest eligible
            // view under the pointer. A non-focusable view leaves the current
            // responder intact, as does a failed resign transition.
            if (mouseDown && [hit acceptsFirstResponder])
                (void)[self makeFirstResponder:hit];
        }
        if (mouseDown && event.buttonNumber >= 0 && event.buttonNumber < 32)
            _mouseDownViews[event.buttonNumber] = hit;
    } else if ((mouseUp || mouseDrag) && event.buttonNumber >= 0 && event.buttonNumber < 32) {
        NSView *captured = _mouseDownViews[event.buttonNumber];
        if (captured)
            mouseTarget = captured;
        if (mouseUp)
            _mouseDownViews[event.buttonNumber] = nil;
    }
    (void)pears_dispatch_mouse(event.type, (__bridge void *)mouseTarget,
                               (__bridge void *)event, &mouseCallbacks);
}
- (BOOL)performKeyEquivalent:(NSEvent *)event
{
    if (event == nil || event.type != NSEventTypeKeyDown)
        return NO;

    NSMutableArray<NSResponder *> *visited = [[NSMutableArray alloc] init];
    NSResponder *first = [self pearsKeyEventResponder];
    BOOL isTab = event.keyCode == 48 &&
        (event.modifierFlags & (NSEventModifierFlagCommand |
                                NSEventModifierFlagOption)) == 0;
    if (isTab) {
        if ((event.modifierFlags & NSEventModifierFlagShift) != 0)
            [self selectPreviousKeyView:nil];
        else
            [self selectNextKeyView:nil];
        return YES;
    }
    for (NSResponder *responder = first;
         responder != nil &&
         [visited indexOfObjectIdenticalTo:responder] == NSNotFound;
         responder = responder.nextResponder) {
        [visited addObject:responder];
        if ([responder performKeyEquivalent:event])
            return YES;
    }

    // Escape is a window-level cancel command; key equivalents are still
    // offered to the focused responder first.
    if (event.keyCode == 53 &&
        [first tryToPerform:@selector(cancelOperation:) with:nil])
        return YES;

    if (event.keyCode != 36 && event.keyCode != 76)
        return NO;
    NSButtonCell *button = (NSButtonCell *)_defaultButtonCell;
    if (button == nil || !button.isEnabled ||
        _wFlags.defaultButtonCellKEDisabled ||
        _wFlags.defaultButtonCellKETemporarilyDisabled)
        return NO;
    NSString *keyEquivalent = button.keyEquivalent;
    if (keyEquivalent.length != 0 &&
        ![keyEquivalent isEqualToString:@"\r"] &&
        ![keyEquivalent isEqualToString:@"\n"])
        return NO;
    NSEventModifierFlags modifierMask = NSEventModifierFlagDeviceIndependentFlagsMask;
    if ((event.modifierFlags & modifierMask) !=
        (button.keyEquivalentModifierMask & modifierMask))
        return NO;
    SEL clickSelector = @selector(performClick:);
    if (![button respondsToSelector:clickSelector])
        return NO;
    ((void (*)(id, SEL, id))objc_msgSend)(button, clickSelector, self);
    return YES;
}
- (NSResponder *)firstResponder { return _firstResponder ?: self; }
- (NSView *)initialFirstResponder
{
    return _initialFirstResponderX;
}
- (void)setInitialFirstResponder:(NSView *)view
{
    // Keep the configured view weak, matching the window's ABI slot and avoid
    // retaining a view tree solely because it was selected for initial focus.
    _initialFirstResponderX = view;
    _wFlags.initialFirstResponderTempSet = view != nil;
}
- (BOOL)makeFirstResponder:(NSResponder *)responder
{
    // Callbacks may reenter; reject nested transitions until state is stable.
    if (_changingFirstResponder)
        return NO;
    NSResponder *current = self.firstResponder;
    NSResponder *requested = responder;
    // AppKit only installs responders that belong to this window and affirm
    // they can take focus. A nil request explicitly returns focus to the
    // window; the window itself is also a valid responder.
    if (requested != nil && requested != self) {
        if ([requested isKindOfClass:[NSView class]]) {
            if (((NSView *)requested).window != self)
                return NO;
        }
        if (![requested acceptsFirstResponder])
            return NO;
    }
    if (requested == current)
        return YES;
    _changingFirstResponder = YES;
    BOOL success = NO;
    NSResponder *selected = current;
    @try {
        if (!resign_responder(NULL, (__bridge void *)current))
            return NO;
        if (requested == nil || requested == self) {
            selected = self;
            success = YES;
        } else if ([requested becomeFirstResponder]) {
            selected = requested;
            success = YES;
        } else {
            // A new responder may veto after the old one has resigned. Restore
            // the old responder (and its editor state) before reporting failure.
            (void)[current becomeFirstResponder];
            selected = current;
        }
        _firstResponder = selected == self ? nil : selected;
    } @finally {
        _changingFirstResponder = NO;
    }
    if (!success)
        return NO;

    if ([selected isKindOfClass:[NSControl class]] &&
        [selected respondsToSelector:@selector(isEditable)] &&
        [selected respondsToSelector:@selector(isSelectable)]) {
        BOOL (*getFlag)(id, SEL) = (BOOL (*)(id, SEL))objc_msgSend;
        if (getFlag(selected, @selector(isEditable)) ||
            getFlag(selected, @selector(isSelectable))) {
            (void)[self fieldEditor:YES forObject:selected];
            if ([selected respondsToSelector:@selector(selectText:)])
                ((void (*)(id, SEL, id))objc_msgSend)(
                    selected, @selector(selectText:), self);
        }
    }
    if (current != selected)
        [self pearsClearFieldEditorForOwner:current];
    if ([current isKindOfClass:[NSView class]])
        [(NSView *)current setNeedsDisplay:YES];
    if ([selected isKindOfClass:[NSView class]])
        [(NSView *)selected setNeedsDisplay:YES];
    return YES;
}
- (id)fieldEditor:(BOOL)create forObject:(id)object
{
    if (object == nil)
        return nil;
    NSText *editor = (NSText *)_fieldEditor;
    if (editor != nil && editor.delegate != object) {
        if (!create)
            return nil;
        [self pearsClearFieldEditorForOwner:editor.delegate];
        editor = nil;
    }
    if (editor == nil && create) {
        NSRect frame = [object isKindOfClass:[NSView class]] ?
            [(NSView *)object bounds] : NSZeroRect;
        // TODO: Replace the lightweight editor with the shared NSTextView
        // editor once text-layout and input-context ownership are available.
        editor = [[NSText alloc] initWithFrame:frame];
        if (editor == nil)
            return nil;
        editor.fieldEditor = YES;
        editor.delegate = object;
        editor.nextResponder = [object isKindOfClass:[NSResponder class]] ?
            (NSResponder *)object : nil;
        if ([object respondsToSelector:@selector(isEditable)]) {
            BOOL (*getFlag)(id, SEL) = (BOOL (*)(id, SEL))objc_msgSend;
            editor.editable = getFlag(object, @selector(isEditable));
        }
        if ([object respondsToSelector:@selector(isSelectable)]) {
            BOOL (*getFlag)(id, SEL) = (BOOL (*)(id, SEL))objc_msgSend;
            editor.selectable = getFlag(object, @selector(isSelectable));
        }
        if ([object respondsToSelector:@selector(stringValue)]) {
            id (*getValue)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
            editor.string = getValue(object, @selector(stringValue)) ?: @"";
        }
        if ([object respondsToSelector:@selector(selectedRange)]) {
            NSRange (*getRange)(id, SEL) = (NSRange (*)(id, SEL))objc_msgSend;
            editor.selectedRange = getRange(object, @selector(selectedRange));
        }
        _fieldEditor = editor;
        SEL setEditor = @selector(setFieldEditor:);
        if ([object respondsToSelector:setEditor]) {
            ((void (*)(id, SEL, id))objc_msgSend)(object, setEditor, editor);
        } else if ([object respondsToSelector:@selector(selectText:)]) {
            ((void (*)(id, SEL, id))objc_msgSend)(object,
                                                  @selector(selectText:), self);
        }
    }
    return editor;
}
- (id)defaultButtonCell { return _defaultButtonCell; }
- (void)setDefaultButtonCell:(id)cell
{
    if (cell != nil && ![cell respondsToSelector:@selector(performClick:)])
        return;
    _defaultButtonCell = cell;
}
- (void)pearsClearFieldEditorForOwner:(id)owner
{
    NSText *editor = (NSText *)_fieldEditor;
    if (editor == nil || (owner != nil && editor.delegate != owner))
        return;
    id oldOwner = editor.delegate;
    SEL clearEditor = @selector(setFieldEditor:);
    if ([oldOwner respondsToSelector:clearEditor]) {
        ((void (*)(id, SEL, id))objc_msgSend)(oldOwner, clearEditor, nil);
    } else if ([oldOwner respondsToSelector:@selector(endEditing:)]) {
        ((void (*)(id, SEL, id))objc_msgSend)(oldOwner, @selector(endEditing:),
                                              editor);
    }
    editor.delegate = nil;
    editor.nextResponder = nil;
    _fieldEditor = nil;
}
- (NSResponder *)pearsKeyEventResponder
{
    NSResponder *responder = self.firstResponder;
    NSText *editor = (NSText *)_fieldEditor;
    return editor != nil && editor.delegate == responder ? editor : responder;
}
- (signed char)autorecalculatesKeyViewLoop
{
    return window_state(self)->autorecalculatesKeyViewLoop ? 1 : 0;
}
- (void)setAutorecalculatesKeyViewLoop:(signed char)enabled
{
    PearsNSWindowState *state = window_state(self);
    state->autorecalculatesKeyViewLoop = enabled != 0;
    state->automaticKeyViewLoop = nil;
    if (state->autorecalculatesKeyViewLoop)
        [self _recalculateKeyViewLoopIfNeeded];
}
- (void)_recalculateKeyViewLoopIfNeeded
{
    PearsNSWindowState *state = window_state(self);
    if (!state->autorecalculatesKeyViewLoop) {
        state->automaticKeyViewLoop = nil;
        return;
    }
    NSMutableArray<NSView *> *orderedViews = [[NSMutableArray alloc] init];
    NSMutableArray<NSView *> *visitedViews = [[NSMutableArray alloc] init];
    append_key_loop_views(self.contentView, self, orderedViews, visitedViews);
    state->automaticKeyViewLoop = orderedViews;
}
- (void)recalculateKeyViewLoop
{
    // Keep Tahoe's explicit rebuild entry point backed by associated state,
    // preserving NSWindow's ABI-visible instance layout.
    [self _recalculateKeyViewLoopIfNeeded];
}
- (NSView *)pearsAutomaticKeyViewFollowingView:(NSView *)view backwards:(BOOL)backwards
{
    if (!self.autorecalculatesKeyViewLoop)
        return nil;
    [self _recalculateKeyViewLoopIfNeeded];
    return next_automatic_key_view(self, view, backwards);
}
- (void)selectKeyViewFollowingView:(NSView *)view
{
    if (view == nil)
        view = self.contentView;
    if (self.autorecalculatesKeyViewLoop)
        [self _recalculateKeyViewLoopIfNeeded];
    NSMutableArray<NSView *> *visited = [[NSMutableArray alloc] init];
    NSView *candidate = view.nextKeyView;
    while (candidate != nil &&
           [visited indexOfObjectIdenticalTo:candidate] == NSNotFound) {
        [visited addObject:candidate];
        if (candidate.window == self && view_is_enabled_for_key_loop(candidate)) {
            (void)[self makeFirstResponder:candidate];
            return;
        }
        candidate = candidate.nextKeyView;
    }
    if (self.autorecalculatesKeyViewLoop) {
        candidate = next_automatic_key_view(self, view, NO);
        if (candidate != nil)
            (void)[self makeFirstResponder:candidate];
    }
}
- (void)selectKeyViewPrecedingView:(NSView *)view
{
    NSView *currentView = view;
    if (currentView == nil) {
        NSResponder *responder = self.firstResponder;
        currentView = [responder isKindOfClass:[NSView class]] ?
            (NSView *)responder : self.contentView;
    }
    if (currentView == nil)
        return;
    NSMutableArray<NSView *> *visited = [[NSMutableArray alloc] init];
    NSView *candidate = currentView.previousKeyView;
    while (candidate != nil &&
           [visited indexOfObjectIdenticalTo:candidate] == NSNotFound) {
        [visited addObject:candidate];
        if (candidate.window == self && view_is_enabled_for_key_loop(candidate)) {
            (void)[self makeFirstResponder:candidate];
            return;
        }
        candidate = candidate.previousKeyView;
    }
    if (self.autorecalculatesKeyViewLoop) {
        [self _recalculateKeyViewLoopIfNeeded];
        candidate = next_automatic_key_view(self, currentView, YES);
        if (candidate != nil)
            (void)[self makeFirstResponder:candidate];
    }
}
- (void)selectNextKeyView:(id)sender
{
    (void)sender;
    NSResponder *responder = self.firstResponder;
    NSView *currentView = [responder isKindOfClass:[NSView class]] ?
        (NSView *)responder : self.contentView;
    [self selectKeyViewFollowingView:currentView];
}
- (void)selectPreviousKeyView:(id)sender
{
    (void)sender;
    NSResponder *responder = self.firstResponder;
    NSView *currentView = [responder isKindOfClass:[NSView class]] ?
        (NSView *)responder : self.contentView;
    if (currentView == nil)
        return;
    NSMutableArray<NSView *> *visited = [[NSMutableArray alloc] init];
    NSView *candidate = currentView.previousKeyView;
    while (candidate != nil &&
           [visited indexOfObjectIdenticalTo:candidate] == NSNotFound) {
        [visited addObject:candidate];
        if (candidate.window == self && view_is_enabled_for_key_loop(candidate)) {
            (void)[self makeFirstResponder:candidate];
            return;
        }
        candidate = candidate.previousKeyView;
    }
    if (self.autorecalculatesKeyViewLoop) {
        [self _recalculateKeyViewLoopIfNeeded];
        candidate = next_automatic_key_view(self, currentView, YES);
        if (candidate != nil)
            (void)[self makeFirstResponder:candidate];
    }
}
- (void)makeKeyAndOrderFront:(id)sender
{
    (void)sender;
    if (!_window.window || pears_window_order((PearsWindow *)&_window, 1) != 0)
        return;
    _wFlags.visible = _window.visible ? 1 : 0;
    [self makeKeyWindow];
    [self makeMainWindow];
    // Focus is only initialized for a newly active window. Reordering an
    // already-key window must not steal focus from a responder selected by
    // application code or an activation callback.
    if (self.isKeyWindow && _firstResponder == nil) {
        NSView *initial = self.initialFirstResponder;
        BOOL installedInitialResponder = initial.window == self &&
            view_is_enabled_for_key_loop(initial) &&
            [self makeFirstResponder:initial];
        if (!installedInitialResponder && _firstResponder == nil &&
            self.contentView != nil)
            [self selectKeyViewFollowingView:self.contentView];
    }
    [self display];
}
- (void)orderOut:(id)sender
{
    (void)sender;
    if (!_window.window || pears_window_order((PearsWindow *)&_window, 0) != 0)
        return;
    _wFlags.visible = _window.visible ? 1 : 0;
    [self resignKeyWindow];
    [self resignMainWindow];
}
- (void)orderFront:(id)sender { (void)sender; [self makeKeyAndOrderFront:nil]; }
- (void)orderBack:(id)sender
{
    (void)sender;
    if (!_window.window || pears_window_order((PearsWindow *)&_window, 0) != 0)
        return;
    _wFlags.visible = 0;
    [self resignKeyWindow];
    [self resignMainWindow];
}
- (void)orderFrontRegardless { [self orderFront:nil]; }
- (NSArray<NSWindow *> *)sheets
{
    return [mutable_sheets(self, NO) copy] ?: @[];
}
- (NSWindow *)attachedSheet { return self.sheets.lastObject; }
- (NSWindow *)sheetParent { return sheet_parent(self); }
- (BOOL)isSheet { return self.sheetParent != nil; }
- (void)beginSheet:(NSWindow *)sheet completionHandler:(void (^)(NSInteger))handler
{
    if (!sheet || sheet == self || sheet.sheetParent || window_is_closing(self) ||
        window_is_closing(sheet) || sheet_relationship_would_cycle(self, sheet))
        return;
    NSMutableArray *children = mutable_sheets(self, YES);
    if ([children containsObject:sheet])
        return;
    [children addObject:sheet];
    PearsWindowSheetParent *parent = [[PearsWindowSheetParent alloc] init];
    parent.window = self;
    objc_setAssociatedObject(sheet, &pearsNSWindowSheetParentKey, parent,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(sheet, &pearsNSWindowSheetCompletionKey,
                             [handler copy], OBJC_ASSOCIATION_COPY_NONATOMIC);
    [sheet makeKeyAndOrderFront:nil];
}
- (void)endSheet:(NSWindow *)sheet
{
    [self endSheet:sheet returnCode:-1000];
}
- (void)endSheet:(NSWindow *)sheet returnCode:(NSInteger)returnCode
{
    if (!sheet || sheet_parent(sheet) != self)
        return;
    // Detach before calling out to orderOut:. Window subclasses and backend
    // notifications may re-enter endSheet:, and completion handlers must see
    // the completed relationship rather than a still-attached sheet.
    [mutable_sheets(self, NO) removeObjectIdenticalTo:sheet];
    objc_setAssociatedObject(sheet, &pearsNSWindowSheetParentKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    void (^completion)(NSInteger) = objc_getAssociatedObject(
        sheet, &pearsNSWindowSheetCompletionKey);
    objc_setAssociatedObject(sheet, &pearsNSWindowSheetCompletionKey, nil,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    [sheet orderOut:nil];
    if (completion)
        completion(returnCode);
}
- (void)performClose:(id)sender
{
    // A delegate can synchronously close, replace, or detach this window while
    // answering windowShouldClose:. Keep the request strictly ordered: ask
    // once, and only close if the delegate approved the same still-live window.
    SEL shouldCloseSelector = @selector(windowShouldClose:);
    id delegate = self.delegate;
    if (delegate != nil && [delegate respondsToSelector:shouldCloseSelector]) {
        BOOL (*shouldClose)(id, SEL, id) = (BOOL (*)(id, SEL, id))objc_msgSend;
        if (!shouldClose(delegate, shouldCloseSelector, self))
            return;
    }
    (void)sender;
    if (!_window.window || window_is_closing(self))
        return;
    [self close];
}
- (BOOL)isMiniaturized { return window_state(self)->miniaturized; }
- (void)miniaturize:(id)sender
{
    PearsNSWindowState *state = window_state(self);
    if (state->miniaturized || !self.isVisible ||
        (self.styleMask & NSWindowStyleMaskMiniaturizable) == 0)
        return;
    state->frameBeforeMiniaturize = _frame;
    state->miniaturized = YES;
    notify_window_delegate(self, NSWindowWillMiniaturizeNotification,
                           @selector(windowWillMiniaturize:));
    [self orderOut:sender];
    if (!self.isVisible)
        notify_window_delegate(self, NSWindowDidMiniaturizeNotification,
                               @selector(windowDidMiniaturize:));
    else
        state->miniaturized = NO;
}
- (void)deminiaturize:(id)sender
{
    PearsNSWindowState *state = window_state(self);
    if (!state->miniaturized)
        return;
    state->miniaturized = NO;
    if (state->frameBeforeMiniaturize.size.width > 0.0 &&
        state->frameBeforeMiniaturize.size.height > 0.0)
        [self setFrame:state->frameBeforeMiniaturize display:NO];
    [self makeKeyAndOrderFront:sender];
    if (self.isVisible)
        notify_window_delegate(self, NSWindowDidDeminiaturizeNotification,
                               @selector(windowDidDeminiaturize:));
    else
        state->miniaturized = YES;
}
- (void)performMiniaturize:(id)sender
{
    id delegate = self.delegate;
    SEL selector = @selector(windowShouldMiniaturize:);
    if (delegate != nil && [delegate respondsToSelector:selector] &&
        !((BOOL (*)(id, SEL, id))objc_msgSend)(delegate, selector, self))
        return;
    [self miniaturize:sender];
}
- (void)zoom:(id)sender
{
    (void)sender;
    if ((self.styleMask & NSWindowStyleMaskResizable) == 0)
        return;
    PearsNSWindowState *state = window_state(self);
    NSScreen *screen = self.screen;
    if (screen == nil)
        return;
    NSRect target = screen.visibleFrame;
    if (NSWidth(target) <= 0.0 || NSHeight(target) <= 0.0)
        target = screen.frame;
    if (NSWidth(target) <= 0.0 || NSHeight(target) <= 0.0)
        return;
    target.size.width = fmin(state->maximumSize.width,
                             fmax(state->minimumSize.width, target.size.width));
    target.size.height = fmin(state->maximumSize.height,
                              fmax(state->minimumSize.height, target.size.height));
    NSSize ratio = state->contentAspectRatio;
    if (ratio.width > 0.0 && ratio.height > 0.0) {
        double scale = fmin(target.size.width / ratio.width,
                            target.size.height / ratio.height);
        target.size = NSMakeSize(ratio.width * scale, ratio.height * scale);
        target.size.width = fmin(state->maximumSize.width,
            fmax(state->minimumSize.width, target.size.width));
        target.size.height = fmin(state->maximumSize.height,
            fmax(state->minimumSize.height, target.size.height));
    }
    NSRect visible = screen.visibleFrame;
    target.origin.x = fmax(visible.origin.x,
        fmin(target.origin.x, NSMaxX(visible) - target.size.width));
    target.origin.y = fmax(visible.origin.y,
        fmin(target.origin.y, NSMaxY(visible) - target.size.height));

    NSRect current = _frame;
    BOOL alreadyZoomed = state->zoomed &&
        fabs(current.origin.x - target.origin.x) < 0.5 &&
        fabs(current.origin.y - target.origin.y) < 0.5 &&
        fabs(current.size.width - target.size.width) < 0.5 &&
        fabs(current.size.height - target.size.height) < 0.5;
    if (alreadyZoomed) {
        NSRect restore = state->frameBeforeZoom;
        [self setFrame:restore display:YES];
        state->zoomed = NSEqualRects(_frame, restore) ? NO : YES;
        return;
    }

    [self setFrame:target display:YES];
    if (!NSEqualRects(_frame, current)) {
        state->frameBeforeZoom = current;
        state->zoomed = YES;
    }
}
- (void)toggleFullScreen:(id)sender
{
    PearsNSWindowState *state = window_state(self);
    if ((self.styleMask & NSWindowStyleMaskTitled) == 0 ||
        (self.styleMask & NSWindowStyleMaskResizable) == 0)
        return;
    // TODO: Native fullscreen needs an allocated, lifecycle-managed space.
    // WindowServer only exposes assigning a window to a numeric space and
    // switching the active space; it has no create/delete/list operation or
    // space-ID allocator. Do not guess an ID or steal another client's space.
    // Keep the reversible display-bounds fallback until that protocol exists.
    if (!state->fullScreen) {
        if ((state->collectionBehavior & NSWindowCollectionBehaviorFullScreenNone) != 0)
            return;
        NSScreen *screen = self.screen;
        if (screen == nil)
            return;
        NSRect target = screen.frame;
        if (NSWidth(target) <= 0.0 || NSHeight(target) <= 0.0)
            return;
        state->frameBeforeFullScreen = _frame;
        state->zoomedBeforeFullScreen = state->zoomed;
        state->zoomed = NO;
        state->fullScreen = YES;
        [self setFrame:target display:YES];
        if (!NSEqualRects(_frame, target)) {
            state->fullScreen = NO;
            state->zoomed = state->zoomedBeforeFullScreen;
        }
    } else {
        NSRect restore = state->frameBeforeFullScreen;
        state->fullScreen = NO;
        [self setFrame:restore display:YES];
        if (!NSEqualRects(_frame, restore))
            state->fullScreen = YES;
        else
            state->zoomed = state->zoomedBeforeFullScreen;
    }
    (void)sender;
}
- (void)performZoom:(id)sender
{
    id delegate = self.delegate;
    NSScreen *screen = self.screen;
    if (screen == nil)
        return;
    NSRect target = screen.visibleFrame;
    if (NSWidth(target) <= 0.0 || NSHeight(target) <= 0.0)
        target = screen.frame;
    SEL selector = @selector(windowShouldZoom:toFrame:);
    if (delegate != nil && [delegate respondsToSelector:selector] &&
        !((BOOL (*)(id, SEL, id, NSRect))objc_msgSend)(delegate, selector,
                                                       self, target))
        return;
    [self zoom:sender];
}
- (void)endEditingFor:(id)object
{
    id fieldEditor = _fieldEditor;
    id activeEditor = fieldEditor ?: _firstResponder;
    if (activeEditor == nil || activeEditor == self)
        return;

    id editorDelegate = nil;
    SEL delegateSelector = @selector(delegate);
    if ([activeEditor respondsToSelector:delegateSelector])
        editorDelegate = ((id (*)(id, SEL))objc_msgSend)(activeEditor,
                                                          delegateSelector);
    if (object != nil && object != self && object != activeEditor &&
        object != editorDelegate)
        return;

    SEL unmarkTextSelector = @selector(unmarkText);
    if ([activeEditor respondsToSelector:unmarkTextSelector])
        ((void (*)(id, SEL))objc_msgSend)(activeEditor, unmarkTextSelector);

    if (![self makeFirstResponder:nil])
        return;

    id control = fieldEditor != nil && editorDelegate != nil ?
        editorDelegate : activeEditor;
    if ([control respondsToSelector:@selector(textShouldEndEditing:)] &&
        [control respondsToSelector:@selector(textDidEndEditing:)])
        return;
    SEL endEditingSelector = @selector(textDidEndEditing:);
    if ([control respondsToSelector:endEditingSelector]) {
        NSNotification *notification = [NSNotification
            notificationWithName:NSControlTextDidEndEditingNotification
                          object:control userInfo:nil];
        ((void (*)(id, SEL, id))objc_msgSend)(control, endEditingSelector,
                                               notification);
    }
    if ([control isKindOfClass:[NSControl class]]) {
        NSControl *textControl = control;
        if (textControl.action != NULL)
            (void)[textControl sendAction:textControl.action to:textControl.target];
    }
}
- (void)pearsPointerLeftWindow
{
    PearsNSWindowState *state = window_state(self);
    if (state->hoveredChromeButton < 0)
        return;
    state->hoveredChromeButton = -1;
    [self display];
}
- (int)pearsFlushSurface
{
    return pears_surface_flush((PearsSurface *)&_surface);
}
- (void)display
{
    if (_displaying || !_window.window || !_contentView)
        return;
    PearsWSBitmap bitmap;
    if (pears_ws_surface_bitmap((PearsSurface *)&_surface, &bitmap) != 0)
        return;
    _displaying = YES;
    const PearsBitmapDrawOps ops = {
        create_bitmap_context, draw_content, destroy_bitmap_context, flush_window_surface
    };
    __attribute__((objc_precise_lifetime)) NSView *view = _contentView;
    PearsDrawContext context = {self, view};
    @try {
        (void)pears_bitmap_draw(&bitmap, &ops, &context);
    } @finally {
        _displaying = NO;
        if (_closePending) {
            _closePending = NO;
            [self close];
        }
    }
}
- (void)close
{
    if (_displaying) {
        _closePending = YES;
        return;
    }
    if (window_is_closing(self))
        return;
    set_window_closing(self, YES);
    if (![objc_getAssociatedObject(self, &pearsNSWindowWillClosePostedKey) boolValue]) {
        objc_setAssociatedObject(self, &pearsNSWindowWillClosePostedKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        notify_window_delegate(self, NSWindowWillCloseNotification,
                               @selector(windowWillClose:));
    }
    // Commit any active field editor while its owning window is still intact.
    // Marking the close first keeps an editor callback from recursively closing
    // this window a second time.
    [self endEditingFor:self];
    // Finish descendant sheets first. Their completion handlers may inspect
    // or mutate this window, so leave the enclosing sheet relationship intact
    // until the full child chain has completed.
    while (self.attachedSheet != nil)
        [self endSheet:self.attachedSheet returnCode:-1000];
    NSWindow *parent = sheet_parent(self);
    if (parent != nil)
        [parent endSheet:self returnCode:-1000];
    BOOL hadWindow = _window.window != 0;
    if (hadWindow && _window.visible &&
        pears_window_order((PearsWindow *)&_window, 0) != 0) {
        set_window_closing(self, NO);
        return;
    }
    _wFlags.visible = _window.visible ? 1 : 0;
    [self resignKeyWindow];
    [self resignMainWindow];
    if (_surface.ops && pears_surface_destroy((PearsSurface *)&_surface) != 0) {
        set_window_closing(self, NO);
        return;
    }
    if (hadWindow && pears_window_destroy((PearsWindow *)&_window) != 0) {
        set_window_closing(self, NO);
        return;
    }
    _wFlags.visible = 0;
    if (hadWindow) {
        pears_window_unregister_events(_eventToken);
        _eventToken = 0;
    }
    if (NSApp != nil)
        [NSApp pearsWindowDidClose:self];
}
- (void)dealloc
{
    pears_window_unregister_events(_eventToken);
    if (_surface.ops && pears_surface_destroy((PearsSurface *)&_surface) != 0)
        return;
    if (_window.window)
        (void)pears_window_destroy((PearsWindow *)&_window);
}
@end
