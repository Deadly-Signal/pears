// SPDX-License-Identifier: MIT
#include "../src/window/event_router.h"

#include <assert.h>
#include <stdio.h>

typedef struct {
    PearsEventRouter *router;
    uint64_t remove_token;
    int calls;
    uint32_t last_window;
    int remove_on_call;
    int destroy_on_call;
} Receiver;

static void receive(void *context, const PearsRoutedEvent *event)
{
    Receiver *receiver = context;
    receiver->calls++;
    receiver->last_window = event->window;
    if (receiver->remove_on_call) {
        receiver->remove_on_call = 0;
        assert(pears_event_router_remove(receiver->router,
                                         receiver->remove_token));
    }
    if (receiver->destroy_on_call) {
        receiver->destroy_on_call = 0;
        pears_event_router_destroy(receiver->router);
        receiver->router = NULL;
    }
}

int main(void)
{
    PearsEventRouter *router = pears_event_router_create();
    assert(router);
    Receiver first = {.router = router};
    Receiver second = {.router = router};
    Receiver other = {.router = router};
    uint64_t first_token = pears_event_router_add(router, 12, receive, &first);
    uint64_t second_token = pears_event_router_add(router, 12, receive, &second);
    assert(first_token && second_token && first_token != second_token);
    assert(pears_event_router_add(router, 19, receive, &other));

    PearsRoutedEvent event = {.window = 12, .type = 10, .key_code = 42};
    assert(pears_event_router_route(router, &event) == 2);
    assert(first.calls == 1 && second.calls == 1 && other.calls == 0);
    assert(first.last_window == 12);

    // Removal by an earlier callback safely suppresses a later callback.
    first.remove_token = second_token;
    first.remove_on_call = 1;
    assert(pears_event_router_route(router, &event) == 1);
    assert(first.calls == 2 && second.calls == 1);
    assert(!pears_event_router_remove(router, second_token));

    event.window = 99;
    assert(pears_event_router_route(router, &event) == 0);
    event.window = 19;
    assert(pears_event_router_route(router, &event) == 1);
    assert(other.calls == 1);

    assert(pears_event_router_remove(router, first_token));
    assert(pears_event_router_route(router, &(PearsRoutedEvent){.window = 12}) == 0);
    assert(!pears_event_router_add(router, 1, NULL, NULL));
    pears_event_router_destroy(router);

    // A callback may release the router owner. The current dispatch is
    // stopped safely and storage is freed after the active route unwinds.
    router = pears_event_router_create();
    assert(router);
    Receiver destroyer = {.router = router, .destroy_on_call = 1};
    Receiver skipped = {.router = router};
    assert(pears_event_router_add(router, 27, receive, &destroyer));
    assert(pears_event_router_add(router, 27, receive, &skipped));
    assert(pears_event_router_route(router,
                                    &(PearsRoutedEvent){.window = 27}) == 1);
    assert(destroyer.calls == 1 && skipped.calls == 0);
    puts("event router: PASS routing, callback removal, and deferred destruction");
    return 0;
}
