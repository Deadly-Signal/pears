// SPDX-License-Identifier: MIT
#include "ws_transport.h"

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
    switch (event.type) {
    case WS_EV_KEY_DOWN: type = 10; break;
    case WS_EV_KEY_UP: type = 11; break;
    case WS_EV_FLAGS: type = 12; break;
    default: break; // Unknown events must not alias AppKit's key type values.
    }
    *out = (PearsTransportEvent){
        .window = event.wid,
        .type = type,
        .key_code = (unsigned short)event.key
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
        transport->connection = connection;
}

const PearsTransportOps *pears_ws_transport_ops(void)
{
    return &ws_ops;
}

uint8_t *pears_ws_surface_pixel(PearsSurface *surface, unsigned x, unsigned y)
{
    if (!surface || surface->ops != &ws_ops || !surface->bound || !surface->buffer)
        return NULL;

    WSBuffer *buffer = surface->buffer;
    ws_surface *pixels = buffer->cbuf.buf.cpu;
    if (!pixels || !pixels->px || pixels->w <= 0 || pixels->h <= 0 ||
        x >= (unsigned)pixels->w || y >= (unsigned)pixels->h ||
        pixels->stride < (size_t)pixels->w * 4)
        return NULL;

    // Check both the row offset and pixel offset before pointer arithmetic.
    if ((size_t)y > SIZE_MAX / pixels->stride)
        return NULL;
    size_t row = (size_t)y * pixels->stride;
    size_t column = (size_t)x * 4;
    if (column > SIZE_MAX - row || row + column > SIZE_MAX - 4)
        return NULL;
    if (pixels->map && row + column + 4 > pixels->maplen)
        return NULL;
    return pixels->px + row + column;
}
