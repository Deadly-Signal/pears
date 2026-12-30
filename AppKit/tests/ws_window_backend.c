// SPDX-License-Identifier: MIT
#include "../src/window/ws_window_backend.h"
#include <assert.h>
#include <stdio.h>

static int token, connects, creates, orders, moves, frames, releases, fail_release;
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
int main(void)
{
    const PearsWindowBackend *backend = pears_ws_window_backend();
    PearsWindow window = {0};
    assert(pears_window_create(&window, backend, (PearsWindowRect){10.5, 20, 100, 50}) != 0);
    assert(connects == 1 && creates == 0);
    assert(pears_window_create(&window, backend, (PearsWindowRect){10, 20, 100, 50}) == 0);
    assert(pears_ws_shared_connection() == (ws_conn *)&token && connects == 1);
    assert(window.connection == 42 && window.window == 123);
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
