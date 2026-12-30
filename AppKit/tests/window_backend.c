// SPDX-License-Identifier: MIT
#include "../src/window/window_backend.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>

static int region_releases, window_releases, orders, moves;
static int fail_create, fail_order, fail_move, fail_frame, fail_release, frames;
static int connection(void) { return 42; }
static int new_region(PearsWindowRect rect, void **region)
{
    assert(rect.width == 100);
    *region = &region_releases;
    return 0;
}
static int release_region(void *region) { assert(region); region_releases++; return 0; }
static int new_window(int conn, PearsWindowRect rect, void *region, uint32_t *id)
{
    assert(conn == 42 && rect.height == 50 && region);
    *id = 123;
    return fail_create;
}
static int order(int conn, uint32_t id, int mode)
{
    assert(conn == 42 && id == 123 && (mode == 0 || mode == 1));
    orders++;
    return fail_order;
}
static int release(int conn, uint32_t id)
{
    assert(conn == 42 && id == 123);
    window_releases++;
    return fail_release;
}
static int move(int conn, uint32_t id, int x, int y)
{
    assert(conn == 42 && id == 123 && x == -30 && y == 80);
    moves++;
    return fail_move;
}
static int set_frame(int conn, uint32_t id, PearsWindowRect rect)
{
    assert(conn == 42 && id == 123 && rect.x == -30 && rect.y == 80 &&
           rect.width == 200 && rect.height == 75);
    frames++;
    return fail_frame;
}
int main(void)
{
    PearsWindowBackend backend = {
        .connection = connection, .new_region = new_region, .release_region = release_region,
        .new_window = new_window, .order_window = order, .move_window = move,
        .set_frame = set_frame, .release_window = release
    };
    PearsWindow window = {0};
    PearsWindowRect rect = {10, 20, 100, 50};
    assert(pears_window_create(&window, &backend, (PearsWindowRect){NAN, 0, 100, 50}) != 0);
    fail_create = 1;
    assert(pears_window_create(&window, &backend, rect) != 0);
    assert(region_releases == 1 && window_releases == 1 && window.window == 0);
    fail_create = 0;
    assert(pears_window_create(&window, &backend, rect) == 0);
    assert(window.window == 123 && !window.visible && region_releases == 2);
    assert(pears_window_move(&window, 1.5, 80) != 0 && moves == 0);
    fail_move = 1;
    assert(pears_window_move(&window, -30, 80) != 0 && moves == 1);
    fail_move = 0;
    assert(pears_window_move(&window, -30, 80) == 0 && moves == 2);
    assert(pears_window_set_frame(&window, (PearsWindowRect){-30, 80, 200, 75}) == 0);
    assert(pears_window_set_frame(&window, (PearsWindowRect){-30, 80, 200.5, 75}) != 0);
    fail_frame = 1;
    assert(pears_window_set_frame(&window, (PearsWindowRect){-30, 80, 200, 75}) != 0);
    fail_frame = 0;
    assert(pears_window_set_frame(&window, (PearsWindowRect){-30, 80, 200, 75}) == 0 && frames == 3);
    fail_order = 1;
    assert(pears_window_order(&window, 1) != 0 && !window.visible);
    fail_order = 0;
    assert(pears_window_order(&window, 1) == 0 && window.visible);
    assert(pears_window_order(&window, 1) == 0 && orders == 2);
    assert(pears_window_order(&window, 0) == 0 && !window.visible);
    fail_release = 1;
    assert(pears_window_destroy(&window) != 0 && window.window == 123);
    fail_release = 0;
    assert(pears_window_destroy(&window) == 0 && window.window == 0);
    puts("window backend: PASS create, move, ordering, cleanup, failure and retry");
    return 0;
}
