// SPDX-License-Identifier: MIT
#pragma once

#include <stddef.h>
#include <stdint.h>

typedef struct {
    uint32_t window;
    unsigned long type;
    unsigned short key_code;
    int x, y, button;
} PearsRoutedEvent;

typedef void (*PearsEventCallback)(void *context, const PearsRoutedEvent *event);

typedef struct PearsEventRouter PearsEventRouter;

// A successful registration returns a nonzero token. Tokens identify one
// registration, so the same callback/context pair may be registered twice.
PearsEventRouter *pears_event_router_create(void);
void pears_event_router_destroy(PearsEventRouter *router);
uint64_t pears_event_router_add(PearsEventRouter *router, uint32_t window,
                                PearsEventCallback callback, void *context);
int pears_event_router_remove(PearsEventRouter *router, uint64_t token);

// Route one polled event to every callback registered for its window.
// Returns the number of callbacks invoked; zero means no matching receiver.
size_t pears_event_router_route(PearsEventRouter *router,
                                const PearsRoutedEvent *event);
