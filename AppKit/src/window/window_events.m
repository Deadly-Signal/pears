// SPDX-License-Identifier: MIT
#include "window_events.h"
#include "event_router.h"
#include "ws_transport.h"
#include "ws_window_backend.h"
#import <AppKit/NSEvent.h>
#import <AppKit/NSWindow.h>

@interface NSEvent (PearsCreation)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode;
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button;
@end
@interface NSWindow (PearsEventCoordinates)
- (NSPoint)pearsLocationFromServer:(NSPoint)point;
@end

static PearsEventRouter *router;
static ws_conn *event_connection;
static PearsWSTransport event_transport;

static void deliver(void *owner, const PearsRoutedEvent *event)
{
    if (event->type == 0)
        return;
    NSWindow *window = (__bridge NSWindow *)owner;
    NSPoint location = [window pearsLocationFromServer:NSMakePoint(event->x, event->y)];
    NSEvent *nativeEvent = [[NSEvent alloc] initPearsWithType:(NSEventType)event->type
        keyCode:event->key_code location:location button:event->button];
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
            .key_code = event.key_code, .x = event.x, .y = event.y, .button = event.button};
        (void)pears_event_router_route(router, &routed);
    }
    return result;
}
