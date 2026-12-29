// SPDX-License-Identifier: MIT
#pragma once

#include "window_transport.h"
#include <ws_client.h>
#include <stddef.h>
#include <stdint.h>

// The connection remains owned by the caller and must outlive this provider
// and every PearsSurface created with its ops.
typedef struct {
    ws_conn *connection;
    uint32_t held_window;
    int held_buttons;
} PearsWSTransport;

void pears_ws_transport_init(PearsWSTransport *transport, ws_conn *connection);
const PearsTransportOps *pears_ws_transport_ops(void);

typedef struct {
    uint8_t *pixels;
    size_t width, height, stride;
} PearsWSBitmap;

// The view borrows the buffer and is valid only until surface destruction.
int pears_ws_surface_bitmap(PearsSurface *surface, PearsWSBitmap *bitmap);
// Return the mapped BGRA pixel at (x, y), or NULL for invalid/unmapped buffers.
// Coordinates are checked against the surface metadata and row-stride bounds.
uint8_t *pears_ws_surface_pixel(PearsSurface *surface, unsigned x, unsigned y);
