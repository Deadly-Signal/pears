// SPDX-License-Identifier: MIT
#pragma once
#include <stdint.h>

typedef struct { double x, y, width, height; } PearsWindowRect;
typedef struct {
    int (*connection)(void);
    int (*new_region)(PearsWindowRect rect, void **region);
    int (*release_region)(void *region);
    int (*new_window)(int connection, PearsWindowRect rect, void *region, uint32_t *window);
    int (*order_window)(int connection, uint32_t window, int mode);
    // Destination uses the server's integer, top-left screen coordinates.
    int (*move_window)(int connection, uint32_t window, int x, int y);
    int (*set_frame)(int connection, uint32_t window, PearsWindowRect rect);
    int (*release_window)(int connection, uint32_t window);
} PearsWindowBackend;

typedef struct {
    const PearsWindowBackend *backend;
    int connection;
    uint32_t window;
    int visible;
} PearsWindow;

// The backend must outlive the window. Zero-initialize before creating.
int pears_window_create(PearsWindow *window, const PearsWindowBackend *backend, PearsWindowRect rect);
int pears_window_order(PearsWindow *window, int visible);
// Rejects non-integral or out-of-range server coordinates before dispatch.
int pears_window_move(PearsWindow *window, double x, double y);
int pears_window_set_frame(PearsWindow *window, PearsWindowRect rect);
int pears_window_destroy(PearsWindow *window);
const PearsWindowBackend *pears_skylight_backend(void);
