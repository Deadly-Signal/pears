// SPDX-License-Identifier: MIT
#pragma once

typedef struct {
    double x, y;
} PearsViewPoint;

typedef struct {
    double x, y, width, height;
} PearsViewRect;

PearsViewRect pears_view_rect_from_corners(PearsViewPoint a, PearsViewPoint b,
                                           PearsViewPoint c, PearsViewPoint d);

// Map points between a view's local bounds and its parent. The root's parent
// is the window content coordinate space, treated as unflipped.
int pears_view_point_to_parent(PearsViewPoint point, PearsViewRect frame,
                               PearsViewRect bounds, int parent_flipped,
                               int view_flipped, PearsViewPoint *out);
int pears_view_point_from_parent(PearsViewPoint point, PearsViewRect frame,
                                 PearsViewRect bounds, int parent_flipped,
                                 int view_flipped, PearsViewPoint *out);
