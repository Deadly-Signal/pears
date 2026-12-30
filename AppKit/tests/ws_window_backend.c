// SPDX-License-Identifier: MIT
#include "../src/window/ws_window_backend.h"
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

static int token, connects, creates, orders, moves, frames, releases, fail_release;
static int cursor_shape = -1, raw_id, raw_calls, fail_raw;
static uint32_t raw_size;
static uint32_t tracked_window, tracked_identifier;
static int32_t tracked_x, tracked_y, tracked_right, tracked_bottom;

ws_conn *ws_connect(const char *path)
{
    assert(!path);
    connects++;
    return (ws_conn *)&token;
}
int ws_conn_id(ws_conn *c) { assert(c == (ws_conn *)&token); return 42; }
int ws_win_create(ws_conn *c, ws_rect rect, int level, ws_win *out)
{
    assert(c == (ws_conn *)&token && rect.x == 10 && rect.y == 20 &&
           rect.w == 100 && rect.h == 50 && level == 0);
    creates++;
    *out = (ws_win){.id = 123};
    return 0;
}
int ws_win_order(ws_conn *c, ws_win *w, int mode, ws_wid relative)
{
    assert(c == (ws_conn *)&token && w->id == 123 && mode == 1 && relative == 0);
    orders++;
    return 0;
}
int ws_win_move(ws_conn *c, ws_win *w, int x, int y)
{
    assert(c == (ws_conn *)&token && w->id == 123 && x == -5 && y == 55);
    moves++;
    return 0;
}
int ws_win_set_frame(ws_conn *c, ws_win *w, ws_rect rect)
{
    assert(c == (ws_conn *)&token && w->id == 123 && rect.x == -5 && rect.y == 55 &&
           rect.w == 200 && rect.h == 75);
    frames++;
    return 0;
}
int ws_win_release(ws_conn *c, ws_win *w)
{
    assert(c == (ws_conn *)&token && w->id == 123);
    releases++;
    return fail_release;
}
int ws_cursor_set_shape(ws_conn *c, int shape)
{
    assert(c == (ws_conn *)&token);
    cursor_shape = shape;
    return 0;
}
void ws_raw_header(uint8_t *m, uint32_t size, int id)
{
    assert(m != NULL && size >= 0x28);
    raw_size = size;
    raw_id = id;
}
int ws_raw_simple(ws_conn *c, const void *req, size_t n)
{
    assert(c == (ws_conn *)&token && req != NULL && n == raw_size);
    raw_calls++;
    if (raw_id == 30157) {
        const uint8_t *bytes = req;
        assert(n == 0x74);
        assert(bytes[3] & 0x80);
        memcpy(&tracked_window, bytes + 0x34, sizeof(tracked_window));
        memcpy(&tracked_identifier, bytes + 0x3c, sizeof(tracked_identifier));
        memcpy(&tracked_y, bytes + 0x58, sizeof(tracked_y));
        memcpy(&tracked_x, bytes + 0x60, sizeof(tracked_x));
        memcpy(&tracked_right, bytes + 0x64, sizeof(tracked_right));
        memcpy(&tracked_bottom, bytes + 0x68, sizeof(tracked_bottom));
    } else if (raw_id == 30160) {
        const uint8_t *bytes = req;
        assert(n == 0x2c);
        memcpy(&tracked_window, bytes + 0x20, sizeof(tracked_window));
        memcpy(&tracked_identifier, bytes + 0x24, sizeof(tracked_identifier));
    } else {
        assert(0);
    }
    return fail_raw;
}
int main(void)
{
    const PearsWindowBackend *backend = pears_ws_window_backend();
    PearsWindow window = {0};
    assert(pears_window_create(&window, backend, (PearsWindowRect){10.5, 20, 100, 50}) != 0);
    assert(connects == 1 && creates == 0);
    assert(pears_window_create(&window, backend, (PearsWindowRect){10, 20, 100, 50}) == 0);
    assert(pears_ws_shared_connection() == (ws_conn *)&token && connects == 1);
    assert(window.connection == 42 && window.window == 123);
    assert(pears_ws_set_cursor_shape(3) == 0 && cursor_shape == 3);
    assert(pears_ws_tracking_set(123, 77, (PearsWindowRect){4, 9, 20, 11}) == 0);
    assert(raw_id == 30157 && tracked_window == 123 && tracked_identifier == 77 &&
           tracked_x == 4 && tracked_y == 9 && tracked_right == 24 &&
           tracked_bottom == 20 && raw_calls == 1);
    fail_raw = 1;
    assert(pears_ws_tracking_remove(123, 77) == 1 && raw_id == 30160 &&
           tracked_window == 123 && tracked_identifier == 77 && raw_calls == 2);
    fail_raw = 0;
    assert(pears_ws_tracking_remove(123, 77) == 0 && raw_calls == 3);
    assert(pears_window_move(&window, -5, 55) == 0 && moves == 1);
    assert(pears_window_set_frame(&window, (PearsWindowRect){-5, 55, 200, 75}) == 0 && frames == 1);
    assert(pears_window_order(&window, 1) == 0 && orders == 1);
    fail_release = 1;
    assert(pears_window_destroy(&window) != 0 && window.window == 123);
    fail_release = 0;
    assert(pears_window_destroy(&window) == 0 && !window.window && releases == 2);
    puts("ws window backend: PASS same connection, move, bounds, order and release retry");
    return 0;
}
