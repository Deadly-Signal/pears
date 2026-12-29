// SPDX-License-Identifier: MIT
#include "../src/window/window_backend.h"
#include <SkyLight.h>
#include <assert.h>
#include <stdio.h>

static int region_token, releases, order_mode;
int SLSMainConnectionID(void) { return 12; }
CGError SLSNewRegionWithRect(const SLRect *rect, CGSRegionRef *region)
{
    assert(rect->x == 10 && rect->y == 20 && rect->w == 100 && rect->h == 50);
    *region = (CGSRegionRef)&region_token;
    return 0;
}
CGError CGSReleaseRegion(CGSRegionRef region)
{
    assert(region == (CGSRegionRef)&region_token);
    return 0;
}
CGError SLSNewWindow(CGSConnectionID cid, int type, float x, float y,
                     CGSRegionRef region, CGSWindowID *id)
{
    assert(cid == 12 && type == 0 && x == 10 && y == 20);
    assert(region == (CGSRegionRef)&region_token);
    *id = 34;
    return 0;
}
CGError SLSOrderWindow(CGSConnectionID cid, CGSWindowID id, int mode, CGSWindowID relative)
{
    assert(cid == 12 && id == 34 && relative == 0);
    order_mode = mode;
    return 0;
}
CGError SLSReleaseWindow(CGSConnectionID cid, CGSWindowID id)
{
    assert(cid == 12 && id == 34);
    releases++;
    return 0;
}
int main(void)
{
    PearsWindow window = {0};
    assert(pears_window_create(&window, pears_skylight_backend(), (PearsWindowRect){10, 20, 100, 50}) == 0);
    assert(pears_window_order(&window, 1) == 0 && order_mode == 1);
    assert(pears_window_order(&window, 0) == 0 && order_mode == 0);
    assert(pears_window_destroy(&window) == 0 && releases == 1);
    puts("SkyLight adapter: PASS argument forwarding and lifecycle");
    return 0;
}
