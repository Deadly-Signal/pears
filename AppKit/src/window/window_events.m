// SPDX-License-Identifier: MIT
#include "window_events.h"
#include "event_router.h"
#include "ws_transport.h"
#include "ws_window_backend.h"
#import <AppKit/NSEvent.h>
#import <AppKit/NSWindow.h>

@interface NSEvent (PearsCreation)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode;
@end

static PearsEventRouter *router;

static void deliver(void *owner, const PearsRoutedEvent *event)
{
    if (event->type == 0)
        return;
    NSWindow *window = (__bridge NSWindow *)owner;
    NSEvent *key = [[NSEvent alloc] initPearsWithType:(NSEventType)event->type
                                              keyCode:event->key_code];
    [window sendEvent:key];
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
    PearsWSTransport transport;
    pears_ws_transport_init(&transport, connection);
    PearsTransportEvent event = {0};
    int result = pears_transport_poll(pears_ws_transport_ops(), &transport,
                                      ws_conn_id(connection), &event);
    if (result == 1) {
        PearsRoutedEvent routed = {event.window, event.type, event.key_code};
        (void)pears_event_router_route(router, &routed);
    }
    return result;
}
