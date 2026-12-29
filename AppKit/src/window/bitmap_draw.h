// SPDX-License-Identifier: MIT
#pragma once
#include "ws_transport.h"

typedef struct {
    void *(*create_context)(void *context, const PearsWSBitmap *bitmap);
    int (*draw)(void *context, void *graphics);
    void (*destroy_context)(void *context, void *graphics);
    int (*flush)(void *context);
} PearsBitmapDrawOps;

// The draw callback borrows the context and pixels only during this call.
int pears_bitmap_draw(const PearsWSBitmap *bitmap, const PearsBitmapDrawOps *ops, void *context);
