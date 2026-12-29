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
int pears_window_destroy(PearsWindow *window);
const PearsWindowBackend *pears_skylight_backend(void);
