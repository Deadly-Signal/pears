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

PearsViewRect pears_view_rect_from_corners(PearsViewPoint a, PearsViewPoint b,
                                           PearsViewPoint c, PearsViewPoint d)
{
    if (!isfinite(a.x) || !isfinite(a.y) || !isfinite(b.x) ||
        !isfinite(b.y) || !isfinite(c.x) || !isfinite(c.y) ||
        !isfinite(d.x) || !isfinite(d.y))
        return (PearsViewRect){0, 0, 0, 0};
    double min_x = fmin(fmin(a.x, b.x), fmin(c.x, d.x));
    double min_y = fmin(fmin(a.y, b.y), fmin(c.y, d.y));
    double max_x = fmax(fmax(a.x, b.x), fmax(c.x, d.x));
    double max_y = fmax(fmax(a.y, b.y), fmax(c.y, d.y));
    if (!isfinite(min_x) || !isfinite(min_y) ||
        !isfinite(max_x) || !isfinite(max_y))
        return (PearsViewRect){0, 0, 0, 0};
    return (PearsViewRect){min_x, min_y, max_x - min_x, max_y - min_y};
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
    if (!isfinite(out->x) || !isfinite(out->y))
        return -1;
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
    if (!isfinite(out->x) || !isfinite(out->y))
        return -1;
    return 0;
}

int pears_view_point_through_hierarchy(PearsViewPoint point,
                                       const PearsViewRect *frames,
                                       const PearsViewRect *bounds,
                                       const int *parent_flipped,
                                       const int *view_flipped,
                                       unsigned int count, int to_root,
                                       PearsViewPoint *out)
{
    if (!out || count > PEARS_VIEW_COORDINATE_MAX_DEPTH ||
        (count && (!frames || !bounds || !parent_flipped || !view_flipped)) ||
        !isfinite(point.x) || !isfinite(point.y))
        return -1;

    PearsViewPoint converted = point;
    if (to_root) {
        for (unsigned int i = 0; i < count; ++i) {
            PearsViewPoint next;
            if (pears_view_point_to_parent(converted, frames[i], bounds[i],
                    parent_flipped[i], view_flipped[i], &next) != 0)
                return -1;
            converted = next;
        }
    } else {
        for (unsigned int i = count; i > 0; --i) {
            PearsViewPoint next;
            unsigned int index = i - 1;
            if (pears_view_point_from_parent(converted, frames[index], bounds[index],
                    parent_flipped[index], view_flipped[index], &next) != 0)
                return -1;
            converted = next;
        }
    }
    *out = converted;
    return 0;
}
