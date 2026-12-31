// SPDX-License-Identifier: MIT
#pragma once
#include <stdint.h>

// A transport context must represent the very same server connection that
// owns the window. The provider and context must outlive all its surfaces.
// A failed destroy must leave its handle valid for retry. Providers with
// destructive-on-error release operations must adapt that behavior.
typedef struct {
    uint32_t window;
    // AppKit event type, internal PEARS_EVENT_* marker, or zero if unsupported.
    unsigned long type;
    unsigned short key_code;
    // Window-server local coordinates, preserved without coordinate conversion.
    int x, y;
    int button;
    // Window-server scroll deltas remain in their provided point/pixel units.
    int delta_x, delta_y;
    int precise_scrolling;
    uint32_t modifier_flags;
    int64_t tracking_number;
    // Version 0 is the original transport payload. Version 1 adds gesture and
    // event metadata; providers must leave these zero for legacy events.
    uint16_t metadata_version;
    uint16_t reserved;
    uint64_t phase;
    uint64_t momentum_phase;
    uint32_t coalescing_count;
    int32_t event_number;
    int32_t click_count;
} PearsTransportEvent;

typedef struct {
    int (*connection_id)(void *context);
    int (*surface_create)(void *context, uint32_t window, void **surface);
    int (*surface_destroy)(void *context, void *surface);
    int (*buffer_create)(void *context, unsigned width, unsigned height, void **buffer);
    int (*buffer_destroy)(void *context, void *buffer);
    int (*surface_bind)(void *context, void *surface, void *buffer);
    int (*surface_flush)(void *context, void *surface);
    int (*set_key)(void *context, uint32_t window);
    // Returns 1 for an event, 0 when empty, negative on error.
    int (*poll_event)(void *context, PearsTransportEvent *event);
} PearsTransportOps;

typedef struct {
    const PearsTransportOps *ops;
    void *context;
    int connection;
    uint32_t window;
    void *surface;
    void *buffer;
    void *retired_buffer;
    int bound;
} PearsSurface;

// Zero-initialize the surface. Cleanup can be retried after any failure.
int pears_surface_create(PearsSurface *surface, const PearsTransportOps *ops, void *context,
                         int connection, uint32_t window, unsigned width, unsigned height);
int pears_surface_flush(PearsSurface *surface);
// Allocate and bind a replacement backing before releasing the current buffer.
// On allocation/bind failure the original backing remains usable.
int pears_surface_resize(PearsSurface *surface, unsigned width, unsigned height);
int pears_surface_destroy(PearsSurface *surface);
int pears_transport_set_key(const PearsTransportOps *ops, void *context, int connection,
                            uint32_t window);
// The caller routes every event by window ID; this never discards another
// window's event or interprets an empty queue as an error.
int pears_transport_poll(const PearsTransportOps *ops, void *context, int connection,
                         PearsTransportEvent *event);
