// SPDX-License-Identifier: MIT
#include "window_backend.h"
#include <float.h>
#include <math.h>
#include <stddef.h>

int pears_window_create(PearsWindow *window, const PearsWindowBackend *backend, PearsWindowRect rect)
{
    if (!window || window->window || !backend || !backend->connection ||
        !backend->new_region || !backend->release_region || !backend->new_window ||
        !backend->order_window || !backend->release_window ||
        !isfinite(rect.x) || !isfinite(rect.y) ||
        !isfinite(rect.width) || !isfinite(rect.height) ||
        fabs(rect.x) > FLT_MAX || fabs(rect.y) > FLT_MAX ||
        rect.width <= 0 || rect.height <= 0)
        return -1;
    int connection = backend->connection();
    if (!connection)
        return -1;
    void *region = NULL;
    int region_result = backend->new_region(rect, &region);
    if (region_result != 0 || !region) {
        if (region)
            (void)backend->release_region(region);
        return -1;
    }
    uint32_t id = 0;
    int result = backend->new_window(connection, rect, region, &id);
    int cleanup = backend->release_region(region);
    if (result != 0 || id == 0 || cleanup != 0) {
        if (id != 0)
            (void)backend->release_window(connection, id);
        return -1;
    }
    *window = (PearsWindow){backend, connection, id, 0};
    return 0;
}

int pears_window_order(PearsWindow *window, int visible)
{
    if (!window || !window->window || !window->backend)
        return -1;
    visible = !!visible;
    if (window->visible == visible)
        return 0;
    if (window->backend->order_window(window->connection, window->window, visible ? 1 : 0))
        return -1;
    window->visible = visible;
    return 0;
}

int pears_window_destroy(PearsWindow *window)
{
    if (!window || !window->window || !window->backend)
        return -1;
    if (window->backend->release_window(window->connection, window->window))
        return -1;
    *window = (PearsWindow){0};
    return 0;
}
