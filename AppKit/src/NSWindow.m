// SPDX-License-Identifier: MIT
#import <AppKit/NSWindow.h>
#import <AppKit/NSView.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSGraphicsContext.h>
#import <Foundation/NSString.h>
#import <CoreGraphics/CGBitmapContext.h>
#import <CoreGraphics/CGColorSpace.h>
#import <objc/runtime.h>
#include <limits.h>
#include <math.h>
#include "window/window_backend.h"
#include "window/ws_window_backend.h"
#include "window/ws_transport.h"
#include "window/responder_transition.h"
#include "window/key_dispatch.h"
#include "window/window_events.h"
#include "window/bitmap_draw.h"
#include "window/view_render.h"
#include "window/event_geometry.h"
#include "window/window_geometry.h"

@interface NSWindow (PearsDrawing)
- (int)pearsFlushSurface;
- (NSPoint)pearsLocationFromServer:(NSPoint)point;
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
    double screenHeight;
    NSString *title;
    __weak NSView *mouseDownViews[32];
}
@end

@implementation PearsNSWindowState
@end

static char pearsNSWindowStateKey;

static PearsNSWindowState *window_state(NSWindow *window)
{
    PearsNSWindowState *state = objc_getAssociatedObject(window, &pearsNSWindowStateKey);
    if (!state) {
        state = [[PearsNSWindowState alloc] init];
        state->title = @"";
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
static int become_responder(void *context, void *responder)
{
    (void)context;
    return [(__bridge NSResponder *)responder becomeFirstResponder];
}

@implementation NSWindow

- (instancetype)initWithContentRect:(NSRect)rect
                          styleMask:(NSWindowStyleMask)style
                            backing:(NSBackingStoreType)backing
                              defer:(BOOL)defer
{
    self = [super init];
    if (self == nil)
        return nil;
    // Decoration, backing modes and deferred creation are not yet implemented.
    if (style != 0 || backing != 2 || defer)
        return nil;
    int screenWidth = 0, screenHeight = 0;
    ws_conn *connection = pears_ws_shared_connection();
    if (!connection || ws_conn_screen(connection, &screenWidth, &screenHeight) != 0 ||
        screenWidth <= 0 || screenHeight <= 0)
        return nil;
    PearsWindowRect cocoaRect = {rect.origin.x, rect.origin.y, rect.size.width, rect.size.height};
    PearsWindowRect serverRect;
    if (pears_window_rect_to_server(cocoaRect, screenHeight, &serverRect) != 0)
        return nil;
    _screenHeight = screenHeight;
    _frame = rect;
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

- (NSView *)contentView { return _contentView; }
- (NSRect)frame { return _frame; }
- (void)setFrame:(NSRect)frame display:(BOOL)display
{
    if (!_window.window || frame.size.width <= 0 || frame.size.height <= 0 ||
        frame.size.width > INT_MAX || frame.size.height > INT_MAX ||
        trunc(frame.size.width) != frame.size.width || trunc(frame.size.height) != frame.size.height)
        return;
    PearsWindowRect cocoaRect = {frame.origin.x, frame.origin.y,
                                 frame.size.width, frame.size.height};
    PearsWindowRect serverRect;
    if (pears_window_rect_to_server(cocoaRect, _screenHeight, &serverRect) != 0)
        return;
    PearsWindowRect oldServerRect;
    if (pears_window_rect_to_server((PearsWindowRect){_frame.origin.x, _frame.origin.y,
            _frame.size.width, _frame.size.height}, _screenHeight, &oldServerRect) != 0 ||
        pears_window_set_frame((PearsWindow *)&_window, serverRect) != 0)
        return;
    if (pears_surface_resize((PearsSurface *)&_surface,
                             (unsigned)frame.size.width, (unsigned)frame.size.height) != 0) {
        // Keep the old backing and restore geometry if replacement allocation failed.
        (void)pears_window_set_frame((PearsWindow *)&_window, oldServerRect);
        return;
    }
    _frame = frame;
    if (_contentView)
        [_contentView setFrame:(NSRect){NSZeroPoint, frame.size}];
    if (display)
        [self display];
}
- (void)setContentSize:(NSSize)size
{
    [self setFrame:(NSRect){_frame.origin, size} display:YES];
}
- (void)setFrameOrigin:(NSPoint)origin
{
    PearsWindowRect cocoaRect = {
        origin.x, origin.y, _frame.size.width, _frame.size.height
    };
    PearsWindowRect serverRect;
    if (pears_window_rect_to_server(cocoaRect, _screenHeight, &serverRect) != 0 ||
        pears_window_move((PearsWindow *)&_window,
                          serverRect.x, serverRect.y) != 0)
        return;
    _frame.origin = origin;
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
    _title = [title copy] ?: @"";
}
- (void)setContentView:(NSView *)view
{
    if (_contentView == view)
        return;
    NSView *previous = _contentView;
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
    if (previous.nextResponder == self)
        previous.nextResponder = nil;
    // A content view is the root of this window's view tree. Detach it from
    // any former parent before making the window its responder successor.
    if (view.superview)
        [view removeFromSuperview];
    _contentView = view;
    view.nextResponder = view ? self : nil;
}
- (BOOL)isVisible { return _window.visible != 0; }
- (NSPoint)pearsLocationFromServer:(NSPoint)point
{
    return NSMakePoint(point.x, pears_event_window_y(_frame.size.height, (int)point.y));
}
- (void)sendEvent:(NSEvent *)event
{
    if (event == nil)
        return;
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
    NSResponder *target = self.firstResponder;
    (void)pears_dispatch_key(event.type, (__bridge void *)target, (__bridge void *)event, &callbacks);
    NSResponder *mouseTarget = _contentView ?: self;
    BOOL mouseDown = event.type == NSEventTypeLeftMouseDown ||
        event.type == NSEventTypeRightMouseDown || event.type == NSEventTypeOtherMouseDown;
    BOOL mouseUp = event.type == NSEventTypeLeftMouseUp ||
        event.type == NSEventTypeRightMouseUp || event.type == NSEventTypeOtherMouseUp;
    BOOL mouseDrag = event.type == NSEventTypeLeftMouseDragged ||
        event.type == NSEventTypeRightMouseDragged || event.type == NSEventTypeOtherMouseDragged;
    if (mouseDown || event.type == NSEventTypeMouseMoved ||
        event.type == NSEventTypeScrollWheel) {
        NSView *hit = [_contentView hitTest:event.locationInWindow];
        if (hit)
            mouseTarget = hit;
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
- (NSResponder *)firstResponder { return _firstResponder ?: self; }
- (BOOL)makeFirstResponder:(NSResponder *)responder
{
    // Callbacks may reenter; reject nested transitions until state is stable.
    if (_changingFirstResponder)
        return NO;
    NSResponder *current = self.firstResponder;
    NSResponder *requested = responder;
    void *selected = NULL;
    const PearsResponderCallbacks callbacks = {resign_responder, become_responder};
    _changingFirstResponder = YES;
    int success = pears_responder_transition(NULL, &callbacks, (__bridge void *)self,
                                             (__bridge void *)current, (__bridge void *)requested,
                                             &selected);
    _firstResponder = selected == (__bridge void *)self ? nil : (__bridge NSResponder *)selected;
    _changingFirstResponder = NO;
    return success ? YES : NO;
}
- (void)makeKeyAndOrderFront:(id)sender
{
    (void)sender;
    [self display];
    if (_window.window && pears_window_order((PearsWindow *)&_window, 1) == 0)
        (void)pears_transport_set_key(pears_ws_transport_ops(), &_transport,
                                      _window.connection, _window.window);
}
- (void)orderOut:(id)sender
{
    (void)sender;
    if (_window.window)
        (void)pears_window_order((PearsWindow *)&_window, 0);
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
    if (_surface.ops && pears_surface_destroy((PearsSurface *)&_surface) != 0)
        return;
    if (_window.window && pears_window_destroy((PearsWindow *)&_window) == 0) {
        pears_window_unregister_events(_eventToken);
        _eventToken = 0;
    }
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
