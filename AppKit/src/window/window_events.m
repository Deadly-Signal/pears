// SPDX-License-Identifier: MIT
#include "window_events.h"
#include "event_router.h"
#include "ws_transport.h"
#include "ws_window_backend.h"
#import <AppKit/NSApplication.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>

@interface NSApplication (PearsServerEventQueue)
- (void)pearsQueueEvent:(NSEvent *)event forWindow:(NSWindow *)window;
@end

@interface NSEvent (PearsWindowTrackingEvent)
- (void)pearsSetWindow:(NSWindow *)window;
@end

@interface NSEvent (PearsCreation)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode;
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button;
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button
                           deltaX:(double)deltaX deltaY:(double)deltaY
                           precise:(BOOL)precise modifierFlags:(NSEventModifierFlags)flags;
- (void)pearsSetTransport:(NSPoint)location flags:(NSEventModifierFlags)flags
                 timestamp:(double)timestamp windowNumber:(long long)windowNumber
                   context:(NSGraphicsContext *)context;
@end
@interface NSWindow (PearsEventCoordinates)
- (NSPoint)pearsLocationFromServer:(NSPoint)point;
- (void)pearsPointerLeftWindow;
- (void)pearsHandleServerFocusGained;
- (void)pearsHandleServerFocusLost;
@end
@interface NSView (PearsWindowTrackingEvents)
- (void)pearsDispatchTrackingEvent:(NSEvent *)event;
- (void)pearsExitTrackingRects;
@end

static PearsEventRouter *router;
static ws_conn *event_connection;
static PearsWSTransport event_transport;

static void deliver(void *owner, const PearsRoutedEvent *event)
{
    if (event->type == 0)
        return;
    NSWindow *window = (__bridge NSWindow *)owner;
    if (event->type == PEARS_EVENT_POINTER_LEFT_WINDOW) {
        [window pearsPointerLeftWindow];
        [window.contentView pearsExitTrackingRects];
        return;
    }
    if (event->type == PEARS_EVENT_FOCUS_IN) {
        [window pearsHandleServerFocusGained];
        return;
    }
    if (event->type == PEARS_EVENT_FOCUS_OUT) {
        [window pearsHandleServerFocusLost];
        return;
    }
    NSPoint location = [window pearsLocationFromServer:NSMakePoint(event->x, event->y)];
    if (event->type == NSEventTypeMouseEntered || event->type == NSEventTypeMouseExited) {
        NSEvent *trackingEvent = [NSEvent enterExitEventWithType:(NSEventType)event->type
            location:location modifierFlags:(NSEventModifierFlags)event->modifier_flags
            timestamp:0.0 windowNumber:0 context:nil eventNumber:event->tracking_number
            trackingNumber:event->tracking_number userData:NULL];
        [trackingEvent pearsSetWindow:window];
        [window.contentView pearsDispatchTrackingEvent:trackingEvent];
        return;
    }
    NSEventType type = (NSEventType)event->type;
    NSEvent *nativeEvent;
    if (type == NSEventTypeScrollWheel) {
        nativeEvent = [[NSEvent alloc] initPearsWithType:type keyCode:event->key_code
            location:location button:event->button deltaX:event->delta_x
            deltaY:event->delta_y precise:event->precise_scrolling != 0
            modifierFlags:event->modifier_flags];
        // TODO: Add a versioned phase extension to PearsTransportEvent and
        // decode it here; the current wire payload has no phase fields.
    } else {
        nativeEvent = [[NSEvent alloc] initPearsWithType:type keyCode:event->key_code
            location:location button:event->button];
    }
    if (nativeEvent == nil)
        return;
    [nativeEvent pearsSetTransport:location flags:event->modifier_flags timestamp:0.0
                      windowNumber:0 context:nil];
    [nativeEvent pearsSetWindow:window];
    if (NSApp != nil)
        [NSApp pearsQueueEvent:nativeEvent forWindow:window];
    else
        [window sendEvent:nativeEvent];
}

uint64_t pears_window_register_events(uint32_t window, void *owner)
{
    if (!owner)
        return 0;
    if (!router)
        router = pears_event_router_create();
    return router ? pears_event_router_add(router, window, deliver, owner) : 0;
}

void pears_window_unregister_events(uint64_t token)
{
    if (router && token)
        (void)pears_event_router_remove(router, token);
}

int pears_window_poll_event(void)
{
    if (!router)
        return 0;
    ws_conn *connection = pears_ws_shared_connection();
    if (!connection)
        return -1;
    if (event_connection != connection) {
        pears_ws_transport_init(&event_transport, connection);
        event_connection = connection;
    }
    PearsTransportEvent event = {0};
    int result = pears_transport_poll(pears_ws_transport_ops(), &event_transport,
                                      ws_conn_id(connection), &event);
    if (result == 1) {
        PearsRoutedEvent routed = {.window = event.window, .type = event.type,
            .key_code = event.key_code, .x = event.x, .y = event.y,
            .button = event.button, .delta_x = event.delta_x,
            .delta_y = event.delta_y, .precise_scrolling = event.precise_scrolling,
            .modifier_flags = event.modifier_flags,
            .tracking_number = event.tracking_number,
            .pointer_event = event.type == NSEventTypeMouseMoved ||
                event.type == NSEventTypeLeftMouseDown ||
                event.type == NSEventTypeLeftMouseUp ||
                event.type == NSEventTypeLeftMouseDragged ||
                event.type == NSEventTypeRightMouseDown ||
                event.type == NSEventTypeRightMouseUp ||
                event.type == NSEventTypeRightMouseDragged ||
                event.type == NSEventTypeOtherMouseDown ||
                event.type == NSEventTypeOtherMouseUp ||
                event.type == NSEventTypeOtherMouseDragged ||
                event.type == NSEventTypeScrollWheel};
        (void)pears_event_router_route(router, &routed);
    }
    return result;
}
