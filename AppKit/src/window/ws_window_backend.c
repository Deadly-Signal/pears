// SPDX-License-Identifier: MIT
#include "ws_window_backend.h"
#include <limits.h>
#include <math.h>
#include <stdlib.h>

typedef struct WindowEntry {
    ws_win window;
    struct WindowEntry *next;
} WindowEntry;

static ws_conn *connection;
static WindowEntry *windows;

ws_conn *pears_ws_shared_connection(void)
{
    if (!connection)
        connection = ws_connect(NULL);
    return connection;
}
int pears_ws_set_cursor_shape(int shape)
{
    ws_conn *conn = pears_ws_shared_connection();
    return conn ? ws_cursor_set_shape(conn, shape) : -1;
}
static int connection_id(void)
{
    ws_conn *conn = pears_ws_shared_connection();
    return conn ? ws_conn_id(conn) : 0;
}
static int new_region(PearsWindowRect rect, void **region)
{
    // Until coordinate conversion is implemented, refuse lossy casts.
    if (rect.x < INT_MIN || rect.x > INT_MAX || rect.y < INT_MIN || rect.y > INT_MAX ||
        rect.width > INT_MAX || rect.height > INT_MAX ||
        trunc(rect.x) != rect.x || trunc(rect.y) != rect.y ||
        trunc(rect.width) != rect.width || trunc(rect.height) != rect.height)
        return -1;
    ws_rect *value = malloc(sizeof(*value));
    if (!value)
        return -1;
    *value = (ws_rect){(int)rect.x, (int)rect.y, (int)rect.width, (int)rect.height};
    *region = value;
    return 0;
}
static int release_region(void *region) { free(region); return 0; }
static WindowEntry *find_window(uint32_t id)
{
    for (WindowEntry *entry = windows; entry; entry = entry->next)
        if (entry->window.id == id)
            return entry;
    return NULL;
}
static int new_window(int cid, PearsWindowRect rect, void *region, uint32_t *id)
{
    (void)rect;
    if (!connection || cid != ws_conn_id(connection) || !region || !id)
        return -1;
    WindowEntry *entry = calloc(1, sizeof(*entry));
    if (!entry)
        return -1;
    if (ws_win_create(connection, *(ws_rect *)region, 0, &entry->window) != 0) {
        free(entry);
        return -1;
    }
    entry->next = windows;
    windows = entry;
    *id = entry->window.id;
    return 0;
}
static int order_window(int cid, uint32_t id, int mode)
{
    WindowEntry *entry = find_window(id);
    if (!connection || cid != ws_conn_id(connection) || !entry)
        return -1;
    return ws_win_order(connection, &entry->window, mode, 0);
}
static int move_window(int cid, uint32_t id, int x, int y)
{
    WindowEntry *entry = find_window(id);
    if (!connection || cid != ws_conn_id(connection) || !entry)
        return -1;
    return ws_win_move(connection, &entry->window, x, y);
}
static int set_frame(int cid, uint32_t id, PearsWindowRect rect)
{
    WindowEntry *entry = find_window(id);
    if (!connection || cid != ws_conn_id(connection) || !entry ||
        rect.x < INT_MIN || rect.x > INT_MAX || rect.y < INT_MIN || rect.y > INT_MAX ||
        rect.width <= 0 || rect.width > INT_MAX || rect.height <= 0 || rect.height > INT_MAX ||
        trunc(rect.x) != rect.x || trunc(rect.y) != rect.y ||
        trunc(rect.width) != rect.width || trunc(rect.height) != rect.height)
        return -1;
    return ws_win_set_frame(connection, &entry->window,
                            (ws_rect){(int)rect.x, (int)rect.y,
                                      (int)rect.width, (int)rect.height});
}
static int release_window(int cid, uint32_t id)
{
    if (!connection || cid != ws_conn_id(connection))
        return -1;
    WindowEntry **link = &windows;
    while (*link && (*link)->window.id != id)
        link = &(*link)->next;
    if (!*link)
        return -1;
    WindowEntry *entry = *link;
    // ws_win_release drops its local pixel mapping even on server error.
    if (ws_win_release(connection, &entry->window) != 0)
        return -1;
    *link = entry->next;
    free(entry);
    return 0;
}
const PearsWindowBackend *pears_ws_window_backend(void)
{
    static const PearsWindowBackend backend = {
        connection_id, new_region, release_region, new_window, order_window,
        move_window, set_frame, release_window
    };
    return &backend;
}
