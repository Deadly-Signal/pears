// SPDX-License-Identifier: MIT
#include "view_coordinates.h"
#include <math.h>

static int valid(PearsViewRect frame, PearsViewRect bounds)
{
    return isfinite(frame.x) && isfinite(frame.y) &&
        isfinite(frame.width) && isfinite(frame.height) &&
        isfinite(bounds.x) && isfinite(bounds.y) &&
        isfinite(bounds.width) && isfinite(bounds.height) &&
        frame.width > 0 && frame.height > 0 &&
        bounds.width > 0 && bounds.height > 0;
}

int pears_view_point_to_parent(PearsViewPoint point, PearsViewRect frame,
                               PearsViewRect bounds, int parent_flipped,
                               int view_flipped, PearsViewPoint *out)
{
    if (!out || !isfinite(point.x) || !isfinite(point.y) || !valid(frame, bounds))
        return -1;
    double sx = frame.width / bounds.width;
    double sy = frame.height / bounds.height * (parent_flipped != view_flipped ? -1 : 1);
    *out = (PearsViewPoint){
        frame.x + (point.x - bounds.x) * sx,
        frame.y + (parent_flipped != view_flipped ? frame.height : 0) +
            (point.y - bounds.y) * sy
    };
    return 0;
}

int pears_view_point_from_parent(PearsViewPoint point, PearsViewRect frame,
                                 PearsViewRect bounds, int parent_flipped,
                                 int view_flipped, PearsViewPoint *out)
{
    if (!out || !isfinite(point.x) || !isfinite(point.y) || !valid(frame, bounds))
        return -1;
    double sx = frame.width / bounds.width;
    double sy = frame.height / bounds.height * (parent_flipped != view_flipped ? -1 : 1);
    *out = (PearsViewPoint){
        bounds.x + (point.x - frame.x) / sx,
        bounds.y + (point.y - frame.y -
            (parent_flipped != view_flipped ? frame.height : 0)) / sy
    };
    return 0;
}
