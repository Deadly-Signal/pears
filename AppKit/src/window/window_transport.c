// SPDX-License-Identifier: MIT
#include "window_transport.h"

static int same_connection(const PearsTransportOps *ops, void *context, int connection)
{
    return ops && ops->connection_id && context && connection > 0 &&
           ops->connection_id(context) == connection;
}

int pears_surface_destroy(PearsSurface *surface)
{
    if (!surface || !same_connection(surface->ops, surface->context, surface->connection))
        return -1;
    // Destroy the surface first so no server-side binding references the buffer.
    if (surface->surface) {
        if (surface->ops->surface_destroy(surface->context, surface->surface))
            return -1;
        surface->surface = 0;
        surface->bound = 0;
    }
    if (surface->buffer) {
        if (surface->ops->buffer_destroy(surface->context, surface->buffer))
            return -1;
        surface->buffer = 0;
    }
    *surface = (PearsSurface){0};
    return 0;
}

int pears_surface_create(PearsSurface *surface, const PearsTransportOps *ops, void *context,
                         int connection, uint32_t window, unsigned width, unsigned height)
{
    if (!surface || surface->ops || !same_connection(ops, context, connection) ||
        !window || !width || !height || !ops->surface_create || !ops->surface_destroy ||
        !ops->buffer_create || !ops->buffer_destroy || !ops->surface_bind || !ops->surface_flush)
        return -1;
    *surface = (PearsSurface){.ops = ops, .context = context, .connection = connection,
                              .window = window};
    if (ops->surface_create(context, window, &surface->surface) || !surface->surface ||
        ops->buffer_create(context, width, height, &surface->buffer) || !surface->buffer ||
        ops->surface_bind(context, surface->surface, surface->buffer)) {
        // Keep any unreleased handles so callers can retry teardown.
        (void)pears_surface_destroy(surface);
        return -1;
    }
    surface->bound = 1;
    return 0;
}

int pears_surface_flush(PearsSurface *surface)
{
    if (!surface || !same_connection(surface->ops, surface->context, surface->connection) ||
        !surface->surface || !surface->buffer || !surface->bound)
        return -1;
    return surface->ops->surface_flush(surface->context, surface->surface);
}

int pears_transport_set_key(const PearsTransportOps *ops, void *context, int connection,
                            uint32_t window)
{
    if (!same_connection(ops, context, connection) || !ops->set_key || !window)
        return -1;
    return ops->set_key(context, window);
}

int pears_transport_poll(const PearsTransportOps *ops, void *context, int connection,
                         PearsTransportEvent *event)
{
    if (!same_connection(ops, context, connection) || !ops->poll_event || !event)
        return -1;
    return ops->poll_event(context, event);
}
