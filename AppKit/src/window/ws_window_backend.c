// SPDX-License-Identifier: MIT
#include "ws_window_backend.h"
#include <limits.h>
#include <math.h>
#include <stdlib.h>
#include <string.h>

typedef struct WindowEntry {
    ws_win window;
    struct WindowEntry *next;
} WindowEntry;

static ws_conn *connection;
static WindowEntry *windows;
static WindowEntry *find_window(uint32_t id);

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
static void write_u32(uint8_t *bytes, size_t offset, uint32_t value)
{
    memcpy(bytes + offset, &value, sizeof(value));
}

int pears_ws_upload_cursor_image(const uint8_t *pixels, unsigned width_px,
                                 unsigned height_px, double width_pts,
                                 double height_pts, double hot_spot_x,
                                 double hot_spot_y)
{
    if (pixels == NULL || width_px == 0 || height_px == 0 ||
        width_px > 0x400 || height_px > 0x400 ||
        !isfinite(width_pts) || !isfinite(height_pts) ||
        !isfinite(hot_spot_x) || !isfinite(hot_spot_y) ||
        width_pts < 1.0 || height_pts < 1.0 ||
        width_pts > 0x400 || height_pts > 0x400 ||
        hot_spot_x < 0.0 || hot_spot_y < 0.0 ||
        hot_spot_x > UINT32_MAX || hot_spot_y > UINT32_MAX)
        return -1;

    size_t pixel_count = (size_t)width_px * (size_t)height_px;
    if (pixel_count > (SIZE_MAX - 0x68) / 4)
        return -1;
    size_t pixel_bytes = pixel_count * 4;
    size_t request_length = 0x68 + pixel_bytes;
    uint8_t *request = calloc(1, request_length);
    if (request == NULL)
        return -1;

    ws_conn *conn = pears_ws_shared_connection();
    if (conn == NULL) {
        free(request);
        return -1;
    }
    ws_raw_header(request, 0x68, 30130);
    request[3] |= 0x80;
    write_u32(request, 0x18, 1);
    request[0x27] = 1;
    write_u32(request, 0x28, (uint32_t)pixel_bytes);
    static const uint8_t ndr[8] = {0, 0, 0, 0, 1, 0, 0, 0};
    memcpy(request + 0x2c, ndr, sizeof(ndr));
    write_u32(request, 0x38, 0);
    uint32_t fields[11] = {
        0, 1, width_px, height_px, (uint32_t)width_pts, (uint32_t)height_pts,
        (uint32_t)hot_spot_x, (uint32_t)hot_spot_y, (uint32_t)pixel_count, 1, 0
    };
    memcpy(request + 0x3c, fields, sizeof(fields));
    memcpy(request + 0x68, pixels, pixel_bytes);
    int result = ws_raw_simple(conn, request, request_length);
    free(request);
    return result;
}

int pears_ws_tracking_set(uint32_t window, uint64_t identifier,
                          PearsWindowRect rect)
{
    ws_conn *conn = pears_ws_shared_connection();
    if (!conn || !window || !identifier || identifier > UINT32_MAX ||
        !find_window(window) || !isfinite(rect.x) || !isfinite(rect.y) ||
        !isfinite(rect.width) || !isfinite(rect.height) ||
        rect.x < INT_MIN || rect.x > INT_MAX || rect.y < INT_MIN ||
        rect.y > INT_MAX || rect.width <= 0 || rect.width > INT_MAX ||
        rect.height <= 0 || rect.height > INT_MAX || trunc(rect.x) != rect.x ||
        trunc(rect.y) != rect.y || trunc(rect.width) != rect.width ||
        trunc(rect.height) != rect.height ||
        rect.x + rect.width > INT_MAX || rect.y + rect.height > INT_MAX)
        return -1;

    uint8_t region[9 * sizeof(uint32_t)];
    write_u32(region, 0, UINT32_C(0x80000000));
    write_u32(region, 4, 2);
    write_u32(region, 8, (uint32_t)(int32_t)rect.y);
    write_u32(region, 12, 4);
    write_u32(region, 16, (uint32_t)(int32_t)rect.x);
    write_u32(region, 20, (uint32_t)(int32_t)(rect.x + rect.width));
    write_u32(region, 24, (uint32_t)(int32_t)(rect.y + rect.height));
    write_u32(region, 28, 2);
    write_u32(region, 32, UINT32_C(0x7fffffff));
    const size_t regionLength = sizeof(region);

    size_t requestLength = 0x50 + regionLength;
    uint8_t *request = calloc(1, requestLength);
    if (!request)
        return -1;
    ws_raw_header(request, (uint32_t)requestLength, 30157);
    // AddTrackingArea is an inline complex-region request. Its descriptors and
    // NDR layout match the WindowServer client's exercised legacy API.
    request[3] |= 0x80;
    write_u32(request, 0x18, 1);
    request[0x25] = 1;
    request[0x27] = 1;
    write_u32(request, 0x28, (uint32_t)regionLength);
    static const uint8_t ndr[8] = {0, 0, 0, 0, 1, 0, 0, 0};
    memcpy(request + 0x2c, ndr, sizeof(ndr));
    write_u32(request, 0x34, window);
    write_u32(request, 0x38, (uint32_t)regionLength);
    write_u32(request, 0x3c, (uint32_t)identifier);
    memcpy(request + 0x50, region, regionLength);
    int result = ws_raw_simple(conn, request, requestLength);
    free(request);
    return result;
}

int pears_ws_tracking_remove(uint32_t window, uint64_t identifier)
{
    ws_conn *conn = pears_ws_shared_connection();
    if (!conn || !window || !identifier || identifier > UINT32_MAX ||
        !find_window(window))
        return -1;
    uint8_t request[0x2c] = {0};
    ws_raw_header(request, sizeof(request), 30160);
    static const uint8_t ndr[8] = {0, 0, 0, 0, 1, 0, 0, 0};
    memcpy(request + 0x18, ndr, sizeof(ndr));
    write_u32(request, 0x20, window);
    write_u32(request, 0x24, (uint32_t)identifier);
    return ws_raw_simple(conn, request, sizeof(request));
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
