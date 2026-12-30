// SPDX-License-Identifier: MIT
#include "event_router.h"

#include <stdlib.h>

typedef struct {
    uint64_t token;
    uint32_t window;
    PearsEventCallback callback;
    void *context;
    int active;
} PearsEventRegistration;

struct PearsEventRouter {
    PearsEventRegistration *registrations;
    size_t count;
    size_t capacity;
    uint64_t next_token;
    uint32_t pointer_window;
    size_t dispatch_depth;
    int destruction_pending;
};

PearsEventRouter *pears_event_router_create(void)
{
    PearsEventRouter *router = calloc(1, sizeof(*router));
    if (router)
        router->next_token = 1;
    return router;
}

void pears_event_router_destroy(PearsEventRouter *router)
{
    if (!router)
        return;
    // A callback may own the last reference and request destruction while a
    // route is walking this storage. Let the outermost route release it.
    if (router->dispatch_depth) {
        router->destruction_pending = 1;
        return;
    }
    free(router->registrations);
    free(router);
}

static void compact(PearsEventRouter *router)
{
    if (router->dispatch_depth)
        return;
    size_t kept = 0;
    for (size_t i = 0; i < router->count; i++) {
        if (router->registrations[i].active)
            router->registrations[kept++] = router->registrations[i];
    }
    router->count = kept;
}

uint64_t pears_event_router_add(PearsEventRouter *router, uint32_t window,
                                PearsEventCallback callback, void *context)
{
    if (!router || !callback)
        return 0;
    if (router->count == router->capacity) {
        size_t capacity = router->capacity ? router->capacity * 2 : 8;
        if (capacity < router->capacity ||
            capacity > (size_t)-1 / sizeof(*router->registrations))
            return 0;
        PearsEventRegistration *items =
            realloc(router->registrations, capacity * sizeof(*items));
        if (!items)
            return 0;
        router->registrations = items;
        router->capacity = capacity;
    }
    uint64_t token = router->next_token++;
    if (!token)
        token = router->next_token++;
    if (!token)
        return 0;
    router->registrations[router->count++] =
        (PearsEventRegistration){token, window, callback, context, 1};
    return token;
}

int pears_event_router_remove(PearsEventRouter *router, uint64_t token)
{
    if (!router || !token)
        return 0;
    for (size_t i = 0; i < router->count; i++) {
        PearsEventRegistration *registration = &router->registrations[i];
        if (registration->active && registration->token == token) {
            uint32_t removed_window = registration->window;
            registration->active = 0;
            compact(router);
            if (router->pointer_window == removed_window) {
                int still_registered = 0;
                for (size_t j = 0; j < router->count; j++) {
                    if (router->registrations[j].active &&
                        router->registrations[j].window == removed_window) {
                        still_registered = 1;
                        break;
                    }
                }
                if (!still_registered)
                    router->pointer_window = 0;
            }
            return 1;
        }
    }
    return 0;
}

static size_t route_window(PearsEventRouter *router, const PearsRoutedEvent *event,
                           size_t end)
{
    size_t invoked = 0;
    for (size_t i = 0; i < end; i++) {
        if (router->destruction_pending)
            break;
        PearsEventRegistration *registration = &router->registrations[i];
        if (registration->active && registration->window == event->window) {
            PearsEventCallback callback = registration->callback;
            void *context = registration->context;
            callback(context, event);
            invoked++;
        }
    }
    return invoked;
}

size_t pears_event_router_route(PearsEventRouter *router,
                                const PearsRoutedEvent *event)
{
    if (!router || !event)
        return 0;
    size_t invoked = 0;
    router->dispatch_depth++;
    // The fixed end boundary excludes callbacks added during this dispatch.
    size_t end = router->count;
    if (event->pointer_event && router->pointer_window != 0 &&
        router->pointer_window != event->window) {
        PearsRoutedEvent leave = {
            .window = router->pointer_window,
            .type = PEARS_EVENT_POINTER_LEFT_WINDOW
        };
        invoked += route_window(router, &leave, end);
    }
    if (event->pointer_event)
        router->pointer_window = event->window;
    if (!router->destruction_pending)
        invoked += route_window(router, event, end);
    router->dispatch_depth--;
    if (router->destruction_pending && !router->dispatch_depth) {
        free(router->registrations);
        free(router);
        return invoked;
    }
    compact(router);
    return invoked;
}
