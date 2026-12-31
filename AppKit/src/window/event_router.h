// SPDX-License-Identifier: MIT
#pragma once

#include <stddef.h>
#include <stdint.h>

typedef struct {
    uint32_t window;
    unsigned long type;
    unsigned short key_code;
    int x, y, button;
    int delta_x, delta_y;
    int precise_scrolling;
    uint32_t modifier_flags;
    int64_t tracking_number;
    uint16_t metadata_version;
    uint64_t phase;
    uint64_t momentum_phase;
    uint32_t coalescing_count;
    int32_t event_number;
    int32_t click_count;
    int pointer_event;
} PearsRoutedEvent;

// Internal marker delivered to the previous window when pointer input moves
// to another registered window in this process.
#define PEARS_EVENT_POINTER_LEFT_WINDOW ((unsigned long)-1)
// Internal focus markers are outside AppKit's public NSEventType range.
#define PEARS_EVENT_FOCUS_IN ((unsigned long)-2)
#define PEARS_EVENT_FOCUS_OUT ((unsigned long)-3)

typedef void (*PearsEventCallback)(void *context, const PearsRoutedEvent *event);

typedef struct PearsEventRouter PearsEventRouter;

// A successful registration returns a nonzero token. Tokens identify one
// registration, so the same callback/context pair may be registered twice.
PearsEventRouter *pears_event_router_create(void);
void pears_event_router_destroy(PearsEventRouter *router);
uint64_t pears_event_router_add(PearsEventRouter *router, uint32_t window,
                                PearsEventCallback callback, void *context);
int pears_event_router_remove(PearsEventRouter *router, uint64_t token);

// Route one polled event to every callback registered for its window. A
// callback may request destruction; storage is released when the outermost
// active route returns, and the pointer must not be reused after that return.
// Returns the number of callbacks invoked; zero means no matching receiver.
size_t pears_event_router_route(PearsEventRouter *router,
                                const PearsRoutedEvent *event);
