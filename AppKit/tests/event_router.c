// SPDX-License-Identifier: MIT
#include "../src/window/event_router.h"

#include <assert.h>
#include <stdio.h>

typedef struct {
    PearsEventRouter *router;
    uint64_t remove_token;
    int calls;
    uint32_t last_window;
    unsigned long last_type;
    int remove_on_call;
    int destroy_on_call;
} Receiver;

static void receive(void *context, const PearsRoutedEvent *event)
{
    Receiver *receiver = context;
    receiver->calls++;
    receiver->last_window = event->window;
    receiver->last_type = event->type;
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

    // Crossing to another registered window synthesizes a leave for the
    // previous window before routing the new pointer event.
    router = pears_event_router_create();
    assert(router);
    Receiver left = {.router = router};
    Receiver entered = {.router = router};
    assert(pears_event_router_add(router, 30, receive, &left));
    assert(pears_event_router_add(router, 31, receive, &entered));
    PearsRoutedEvent pointer = {.window = 30, .type = 5, .pointer_event = 1};
    assert(pears_event_router_route(router, &pointer) == 1);
    pointer.window = 31;
    assert(pears_event_router_route(router, &pointer) == 2);
    assert(left.calls == 2 && left.last_window == 30 &&
           left.last_type == PEARS_EVENT_POINTER_LEFT_WINDOW);
    assert(entered.calls == 1 && entered.last_window == 31 && entered.last_type == 5);
    pears_event_router_destroy(router);

    router = pears_event_router_create();
    assert(router);
    Receiver removing = {.router = router};
    Receiver removed = {.router = router};
    Receiver destination = {.router = router};
    assert(pears_event_router_add(router, 40, receive, &removing));
    uint64_t removed_token = pears_event_router_add(router, 40, receive, &removed);
    assert(removed_token);
    assert(pears_event_router_add(router, 41, receive, &destination));
    pointer = (PearsRoutedEvent){.window = 40, .type = 5, .pointer_event = 1};
    assert(pears_event_router_route(router, &pointer) == 2);
    removing.remove_token = removed_token;
    removing.remove_on_call = 1;
    pointer.window = 41;
    assert(pears_event_router_route(router, &pointer) == 2);
    assert(removed.calls == 1 && removing.calls == 2 && destination.calls == 1);
    pears_event_router_destroy(router);

    router = pears_event_router_create();
    assert(router);
    Receiver destroyOnLeave = {.router = router};
    Receiver skippedDestination = {.router = router};
    assert(pears_event_router_add(router, 50, receive, &destroyOnLeave));
    assert(pears_event_router_add(router, 51, receive, &skippedDestination));
    pointer = (PearsRoutedEvent){.window = 50, .type = 5, .pointer_event = 1};
    assert(pears_event_router_route(router, &pointer) == 1);
    destroyOnLeave.destroy_on_call = 1;
    pointer.window = 51;
    assert(pears_event_router_route(router, &pointer) == 1);
    assert(destroyOnLeave.calls == 2 && skippedDestination.calls == 0);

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
