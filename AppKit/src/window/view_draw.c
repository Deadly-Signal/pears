// SPDX-License-Identifier: MIT
#include "view_draw.h"
#include <math.h>

static int valid_rect(PearsViewRect rect)
{
    return isfinite(rect.x) && isfinite(rect.y) && isfinite(rect.width) &&
           isfinite(rect.height) && rect.width >= 0.0 && rect.height >= 0.0;
}

PearsViewRect pears_view_rect_intersection(PearsViewRect a, PearsViewRect b)
{
    if (!valid_rect(a) || !valid_rect(b))
        return (PearsViewRect){0, 0, 0, 0};
    if (!isfinite(a.x + a.width) || !isfinite(a.y + a.height) ||
        !isfinite(b.x + b.width) || !isfinite(b.y + b.height))
        return (PearsViewRect){0, 0, 0, 0};
    double left = fmax(a.x, b.x);
    double bottom = fmax(a.y, b.y);
    double right = fmin(a.x + a.width, b.x + b.width);
    double top = fmin(a.y + a.height, b.y + b.height);
    if (!isfinite(right) || !isfinite(top) || right <= left || top <= bottom)
        return (PearsViewRect){left, bottom, 0, 0};
    return (PearsViewRect){left, bottom, right - left, top - bottom};
}

static int draw_view(void *context, void *view, PearsViewRect frame,
                     const PearsViewDrawOps *ops, int is_root, int parent_flipped,
                     void **path, unsigned int depth)
{
    if (!view || depth >= PEARS_VIEW_DRAW_MAX_DEPTH)
        return -1;
    for (unsigned int index = 0; index < depth; ++index)
        if (path[index] == view)
            return -1;
    path[depth] = view;
    if (ops->is_hidden && ops->is_hidden(context, view))
        return 0;
    PearsViewRect bounds = ops->bounds(context, view);
    int flipped = ops->is_flipped(context, view);
    if (!valid_rect(frame) || !valid_rect(bounds))
        return -1;
    if (frame.width == 0 || frame.height == 0 || bounds.width == 0 || bounds.height == 0)
        return 0;

    ops->save(context);
    ops->transform(context, frame, bounds, is_root, parent_flipped, flipped);
    if (ops->alpha && ops->set_alpha) {
        double alpha = ops->alpha(context, view);
        if (!isfinite(alpha) || alpha < 0.0 || alpha > 1.0) {
            ops->restore(context);
            return -1;
        }
        ops->set_alpha(context, alpha);
    }
    // Always constrain this view's own drawing to its local bounds.
    ops->save(context);
    ops->clip(context, bounds);
    if (ops->visible_rect) {
        PearsViewRect visible = ops->visible_rect(context, view);
        if (!valid_rect(visible)) {
            ops->restore(context);
            ops->restore(context);
            return -1;
        }
        ops->clip(context, pears_view_rect_intersection(bounds, visible));
    }
    int result = ops->draw(context, view);
    ops->restore(context);

    // Ancestor bounds only constrain descendants when clipsToBounds is set.
    if (result == 0 && ops->clips_to_bounds &&
        ops->clips_to_bounds(context, view))
        ops->clip(context, bounds);
    for (void *child = ops->first_child(context, view);
         result == 0 && child;
         child = ops->next_sibling(context, child)) {
        PearsViewRect child_frame = ops->frame(context, child);
        result = draw_view(context, child, child_frame, ops, 0, flipped,
                           path, depth + 1);
    }
    ops->restore(context);
    return result;
}

int pears_view_draw(void *context, void *root, const PearsViewDrawOps *ops)
{
    if (!root || !ops || !ops->first_child || !ops->next_sibling ||
        !ops->frame || !ops->bounds || !ops->is_flipped || !ops->draw || !ops->save ||
        !ops->restore || !ops->clip || !ops->transform)
        return -1;
    PearsViewRect root_frame = ops->frame(context, root);
    void *path[PEARS_VIEW_DRAW_MAX_DEPTH];
    if (!valid_rect(root_frame))
        return -1;
    return draw_view(context, root, root_frame, ops, 1, 0,
                     path, 0);
}
