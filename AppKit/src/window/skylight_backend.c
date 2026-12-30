// SPDX-License-Identifier: MIT
// Adapter for the open pearOS SkyLight client ABI, not the Tahoe private ABI.
#include "window_backend.h"
#include <SkyLight.h>

static int new_region(PearsWindowRect rect, void **out)
{
    SLRect bounds = {rect.x, rect.y, rect.width, rect.height};
    CGSRegionRef region = 0;
    int result = SLSNewRegionWithRect(&bounds, &region);
    *out = region;
    return result;
}
static int release_region(void *region) { return CGSReleaseRegion(region); }
static int new_window(int connection, PearsWindowRect rect, void *region, uint32_t *id)
{
    return SLSNewWindow(connection, 0, (float)rect.x, (float)rect.y, region, id);
}
static int order_window(int connection, uint32_t id, int mode)
{
    return SLSOrderWindow(connection, id, mode, 0);
}
static int move_window(int connection, uint32_t id, int x, int y)
{
    SLPoint origin = {x, y};
    return SLSMoveWindow(connection, id, &origin);
}
static int release_window(int connection, uint32_t id)
{
    return SLSReleaseWindow(connection, id);
}
const PearsWindowBackend *pears_skylight_backend(void)
{
    static const PearsWindowBackend backend = {
        .connection = SLSMainConnectionID, .new_region = new_region,
        .release_region = release_region, .new_window = new_window,
        .order_window = order_window, .move_window = move_window,
        .set_frame = NULL, .release_window = release_window
    };
    return &backend;
}
