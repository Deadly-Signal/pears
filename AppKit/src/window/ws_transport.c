// SPDX-License-Identifier: MIT
#include "ws_transport.h"
#include "event_router.h"

#include <limits.h>
#include <stdint.h>
#include <stdlib.h>

typedef struct {
    ws_win window;
    uint32_t surface_id;
} WSSurface;

typedef struct {
    ws_cbuf cbuf;
} WSBuffer;

static ws_win make_window(uint32_t id)
{
    ws_win window = {0};
    window.id = id;
    return window;
}

static int connection_id(void *context)
{
    PearsWSTransport *transport = context;
    return transport && transport->connection ? ws_conn_id(transport->connection) : -1;
}

static int surface_create(void *context, uint32_t window_id, void **out)
{
    PearsWSTransport *transport = context;
    if (!transport || !transport->connection || !window_id || !out)
        return -1;
    WSSurface *surface = calloc(1, sizeof(*surface));
    if (!surface)
        return -1;
    surface->window = make_window(window_id);
    if (ws_surface_add(transport->connection, &surface->window, &surface->surface_id)) {
        free(surface);
        return -1;
    }
    *out = surface;
    return 0;
}

static int surface_destroy(void *context, void *handle)
{
    PearsWSTransport *transport = context;
    WSSurface *surface = handle;
    if (!transport || !transport->connection || !surface)
        return -1;
    if (ws_surface_remove(transport->connection, &surface->window, surface->surface_id))
        return -1;
    free(surface);
    return 0;
}

static int buffer_create(void *context, unsigned width, unsigned height, void **out)
{
    PearsWSTransport *transport = context;
    if (!transport || !transport->connection || !out || !width || !height ||
        width > INT_MAX || height > INT_MAX)
        return -1;
    WSBuffer *buffer = calloc(1, sizeof(*buffer));
    if (!buffer)
        return -1;
    if (ws_cbuf_create(transport->connection, (int)width, (int)height, &buffer->cbuf)) {
        free(buffer);
        return -1;
    }
    *out = buffer;
    return 0;
}

static int buffer_destroy(void *context, void *handle)
{
    PearsWSTransport *transport = context;
    WSBuffer *buffer = handle;
    if (!transport || !transport->connection || !buffer)
        return -1;
    // ws_cbuf_release closes and clears the cbuf even when its server request
    // fails, so never leave the handle available for a retry in that case.
    (void)ws_cbuf_release(transport->connection, &buffer->cbuf);
    free(buffer);
    // Local ownership is gone regardless of server response. Reporting the
    // release as complete prevents the generic retry path from reusing a
    // freed handle and accidentally closing unrelated memory.
    return 0;
}

static int surface_bind(void *context, void *surface_handle, void *buffer_handle)
{
    PearsWSTransport *transport = context;
    WSSurface *surface = surface_handle;
    WSBuffer *buffer = buffer_handle;
    if (!transport || !transport->connection || !surface || !buffer)
        return -1;
    return ws_surface_bind_buffer(transport->connection, &surface->window,
                                  surface->surface_id, &buffer->cbuf);
}

static int surface_flush(void *context, void *handle)
{
    PearsWSTransport *transport = context;
    WSSurface *surface = handle;
    if (!transport || !transport->connection || !surface)
        return -1;
    return ws_surface_flush(transport->connection, &surface->window,
                            surface->surface_id, NULL);
}

static int set_key(void *context, uint32_t window_id)
{
    PearsWSTransport *transport = context;
    if (!transport || !transport->connection || !window_id)
        return -1;
    ws_win window = make_window(window_id);
    return ws_win_set_key(transport->connection, &window);
}

static int poll_event(void *context, PearsTransportEvent *out)
{
    PearsWSTransport *transport = context;
    if (!transport || !transport->connection || !out)
        return -1;

    // Read one connection-pushed event. The caller routes it by its window ID.
    ws_event event = {0};
    int rc = ws_conn_next_pushed_event(transport->connection, 0, &event);
    if (rc <= 0)
        return rc;
    unsigned long type = 0;
    int event_button = 0;
    switch (event.type) {
    case WS_EV_KEY_DOWN: type = 10; break;
    case WS_EV_KEY_UP: type = 11; break;
    case WS_EV_FLAGS: type = 12; break;
    case WS_EV_FOCUS_IN: type = PEARS_EVENT_FOCUS_IN; break;
    case WS_EV_FOCUS_OUT: type = PEARS_EVENT_FOCUS_OUT; break;
    case WS_EV_SCROLL: type = 22; break;
    case WS_EV_TRACK_ENTER: type = 8; break;
    case WS_EV_TRACK_EXIT: type = 9; break;
    case WS_EV_MOUSE_MOVE:
        event_button = 0;
        while (event_button < (int)(sizeof(int) * 8 - 1) &&
               !(event.buttons & (1 << event_button)))
            event_button++;
        type = !event.buttons ? 5 : event_button == 0 ? 6 :
               event_button == 1 ? 7 : 27;
        break;
    case WS_EV_MOUSE_DOWN:
        type = 1;
        {
        int pressed = transport->held_window == event.wid
            ? event.buttons & ~transport->held_buttons : event.buttons;
        int mask = pressed ? pressed : 1;
        int ordinal = 0;
        while ((mask & 1) == 0 && ordinal < (int)(sizeof(int) * 8 - 1)) {
            mask >>= 1;
            ordinal++;
        }
        event_button = ordinal;
        type = ordinal == 0 ? 1 : ordinal == 1 ? 3 : 25;
        transport->held_window = event.wid;
        transport->held_buttons = event.buttons;
        break;
        }
    case WS_EV_MOUSE_UP: {
        int released = transport->held_window == event.wid
            ? transport->held_buttons & ~event.buttons : 1;
        // NSEvent buttonNumber is an ordinal, not a bit mask. Prefer the first
        // released button; the server can send multiple-button transitions.
        int mask = released ? released : 1;
        int ordinal = 0;
        while ((mask & 1) == 0 && ordinal < (int)(sizeof(int) * 8 - 1)) {
            mask >>= 1;
            ordinal++;
        }
        event_button = ordinal;
        type = ordinal == 0 ? 2 : ordinal == 1 ? 4 : 26;
        transport->held_window = event.wid;
        transport->held_buttons = event.buttons;
        break;
    }
    default: break; // Unknown events must not alias AppKit's key type values.
    }
    *out = (PearsTransportEvent){
        .window = event.wid,
        .type = type,
        .key_code = (unsigned short)event.key,
        .x = event.x,
        .y = event.y,
        .button = event_button,
        .delta_x = event.dx,
        .delta_y = event.dy,
        .precise_scrolling = event.continuous != 0,
        .modifier_flags = event.flags,
        .tracking_number = (int64_t)((uint64_t)(uint32_t)event.key |
                                     ((uint64_t)(uint32_t)event.dy << 32)),
        // WindowServer's current ws_event and pushed-event payload contain no
        // phase, momentum, coalescing, event-number, or click-count fields.
        // Do not infer these from event timing or type: doing so would invent
        // semantics (especially for discrete wheel input). Emit the stable v0
        // representation until the server publishes a versioned payload.
        .metadata_version = 0,
        .reserved = 0,
        .phase = 0,
        .momentum_phase = 0,
        .coalescing_count = 0,
        .event_number = 0,
        .click_count = 0
    };
    return 1;
}

static const PearsTransportOps ws_ops = {
    connection_id, surface_create, surface_destroy, buffer_create, buffer_destroy,
    surface_bind, surface_flush, set_key, poll_event
};

void pears_ws_transport_init(PearsWSTransport *transport, ws_conn *connection)
{
    if (transport)
        *transport = (PearsWSTransport){.connection = connection};
}

const PearsTransportOps *pears_ws_transport_ops(void)
{
    return &ws_ops;
}

int pears_ws_surface_bitmap(PearsSurface *surface, PearsWSBitmap *bitmap)
{
    if (!surface || surface->ops != &ws_ops || !surface->bound || !surface->buffer || !bitmap)
        return -1;
    WSBuffer *buffer = surface->buffer;
    ws_surface *pixels = buffer->cbuf.buf.cpu;
    if (!pixels || !pixels->px || pixels->w <= 0 || pixels->h <= 0 ||
        buffer->cbuf.buf.fourcc != WS_FOURCC_ARGB8888 ||
        pixels->stride < (size_t)pixels->w * 4 ||
        (size_t)pixels->h > SIZE_MAX / pixels->stride ||
        (pixels->map && pixels->stride * (size_t)pixels->h > pixels->maplen))
        return -1;
    *bitmap = (PearsWSBitmap){pixels->px, (size_t)pixels->w,
                              (size_t)pixels->h, pixels->stride};
    return 0;
}

uint8_t *pears_ws_surface_pixel(PearsSurface *surface, unsigned x, unsigned y)
{
    PearsWSBitmap bitmap;
    if (pears_ws_surface_bitmap(surface, &bitmap) || x >= bitmap.width || y >= bitmap.height)
        return NULL;
    return bitmap.pixels + (size_t)y * bitmap.stride + (size_t)x * 4;
}
