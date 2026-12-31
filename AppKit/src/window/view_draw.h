// SPDX-License-Identifier: MIT
#pragma once

/* Framework-neutral geometry and depth-first view drawing traversal. */
#define PEARS_VIEW_DRAW_MAX_DEPTH 256
typedef struct {
    double x;
    double y;
    double width;
    double height;
} PearsViewRect;

typedef struct {
    void *(*first_child)(void *context, void *view);
    void *(*next_sibling)(void *context, void *view);
    PearsViewRect (*frame)(void *context, void *view);
    PearsViewRect (*bounds)(void *context, void *view);
    int (*is_flipped)(void *context, void *view);
    int (*draw)(void *context, void *view);
    void (*save)(void *context);
    void (*restore)(void *context);
    void (*clip)(void *context, PearsViewRect rect);
    void (*transform)(void *context, PearsViewRect frame, PearsViewRect bounds,
                      int is_root, int parent_flipped, int view_flipped);
    int (*is_hidden)(void *context, void *view);
    PearsViewRect (*visible_rect)(void *context, void *view);
    double (*alpha)(void *context, void *view);
    void (*set_alpha)(void *context, double alpha);
    int (*clips_to_bounds)(void *context, void *view);
} PearsViewDrawOps;

/*
 * Draw root and its descendants. The root's frame is in parent coordinates;
 * its bounds define the local clipping rectangle. Child frames are in their
 * parent's bounds coordinates. Save/restore brackets each view, clip is given
 * in that view's local coordinates. Coordinates use a y-up root bitmap;
 * is_flipped selects a view-local y-down coordinate system. Transform maps
 * parent coordinates into child coordinates, including orientation changes.
 * Returns zero on success, -1 for invalid operations, or the first nonzero
 * result returned by a draw callback.
 */
int pears_view_draw(void *context, void *root, const PearsViewDrawOps *ops);

/* Intersect two finite, non-negative rectangles; invalid input yields empty. */
PearsViewRect pears_view_rect_intersection(PearsViewRect a, PearsViewRect b);
