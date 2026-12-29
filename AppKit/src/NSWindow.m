// SPDX-License-Identifier: MIT
#import <AppKit/NSWindow.h>
#import <AppKit/NSView.h>
#import <AppKit/NSEvent.h>
#include "window/window_backend.h"
#include "window/ws_window_backend.h"
#include "window/ws_transport.h"
#include "window/responder_transition.h"
#include "window/key_dispatch.h"
#include "window/window_events.h"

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

@implementation NSWindow {
    PearsWindow _window;
    PearsWSTransport _transport;
    PearsSurface _surface;
    uint64_t _eventToken;
    NSView *_contentView;
    __weak NSResponder *_firstResponder;
    BOOL _changingFirstResponder;
}

- (instancetype)initWithContentRect:(NSRect)rect
                          styleMask:(NSWindowStyleMask)style
                            backing:(NSBackingStoreType)backing
                              defer:(BOOL)defer
{
    self = [super init];
    if (self == nil)
        return nil;
    // Decoration, backing modes, deferred creation and coordinate conversion
    // are not yet implemented; reject them instead of claiming support.
    if (style != 0 || backing != 2 || defer)
        return nil;
    PearsWindowRect serverRect = {rect.origin.x, rect.origin.y, rect.size.width, rect.size.height};
    if (pears_window_create(&_window, pears_ws_window_backend(), serverRect) != 0)
        return nil;
    pears_ws_transport_init(&_transport, pears_ws_shared_connection());
    if (pears_surface_create(&_surface, pears_ws_transport_ops(), &_transport,
                             _window.connection, _window.window,
                             (unsigned)rect.size.width, (unsigned)rect.size.height) != 0)
        return nil;
    _eventToken = pears_window_register_events(_window.window, (__bridge void *)self);
    if (!_eventToken)
        return nil;
    return self;
}

- (NSView *)contentView { return _contentView; }
- (void)setContentView:(NSView *)view
{
    if (_contentView.nextResponder == self)
        _contentView.nextResponder = nil;
    _contentView = view;
    view.nextResponder = self;
}
- (BOOL)isVisible { return _window.visible != 0; }
- (void)sendEvent:(NSEvent *)event
{
    if (event == nil)
        return;
    const PearsKeyCallbacks callbacks = {send_key_down, send_key_up, send_flags_changed};
    NSResponder *target = self.firstResponder;
    (void)pears_dispatch_key(event.type, (__bridge void *)target, (__bridge void *)event, &callbacks);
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
    if (pears_window_order(&_window, 1) == 0)
        (void)pears_transport_set_key(pears_ws_transport_ops(), &_transport,
                                      _window.connection, _window.window);
}
- (void)close
{
    if (_surface.ops && pears_surface_destroy(&_surface) != 0)
        return;
    if (_window.window && pears_window_destroy(&_window) == 0) {
        pears_window_unregister_events(_eventToken);
        _eventToken = 0;
    }
}
- (void)dealloc
{
    pears_window_unregister_events(_eventToken);
    if (_surface.ops && pears_surface_destroy(&_surface) != 0)
        return;
    if (_window.window)
        (void)pears_window_destroy(&_window);
}
@end
