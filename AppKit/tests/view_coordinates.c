// SPDX-License-Identifier: MIT
#include "../src/window/view_coordinates.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>

static void close_to(double actual, double expected)
{
    assert(fabs(actual - expected) < 1e-9);
}

int main(void)
{
    PearsViewRect frame = {20, 30, 80, 40};
    PearsViewRect bounds = {5, 7, 40, 20};
    PearsViewPoint local = {15, 12}, parent, roundtrip;

    assert(pears_view_point_to_parent(local, frame, bounds, 0, 0, &parent) == 0);
    close_to(parent.x, 40);
    close_to(parent.y, 40);
    assert(pears_view_point_from_parent(parent, frame, bounds, 0, 0, &roundtrip) == 0);
    close_to(roundtrip.x, local.x);
    close_to(roundtrip.y, local.y);
    PearsViewRect converted = pears_view_rect_from_corners(
        (PearsViewPoint){4, 7}, (PearsViewPoint){4, 2},
        (PearsViewPoint){-1, 7}, (PearsViewPoint){-1, 2});
    close_to(converted.x, -1);
    close_to(converted.y, 2);
    close_to(converted.width, 5);
    close_to(converted.height, 5);

    assert(pears_view_point_to_parent(local, frame, bounds, 0, 1, &parent) == 0);
    close_to(parent.x, 40);
    close_to(parent.y, 60);
    assert(pears_view_point_from_parent(parent, frame, bounds, 0, 1, &roundtrip) == 0);
    close_to(roundtrip.x, local.x);
    close_to(roundtrip.y, local.y);
    assert(pears_view_point_to_parent((PearsViewPoint){15, -4}, frame, bounds,
                                      0, 1, &parent) == 0);
    close_to(parent.y, 92);

    frame.width = 0;
    assert(pears_view_point_to_parent(local, frame, bounds, 0, 0, &parent) != 0);

    PearsViewRect frames[] = {
        {10, 20, 60, 30}, {3, 4, 120, 60}, {-5, 7, 240, 120}
    };
    PearsViewRect boundsChain[] = {
        {2, 3, 30, 15}, {1, 2, 60, 30}, {4, 5, 120, 60}
    };
    int parentFlipped[] = {1, 0, 1};
    int viewFlipped[] = {0, 1, 0};
    PearsViewPoint deep = {12, 8}, global, returned;
    assert(pears_view_point_through_hierarchy(deep, frames, boundsChain,
        parentFlipped, viewFlipped, 3, 1, &global) == 0);
    PearsViewPoint expected = deep;
    for (unsigned int index = 0; index < 3; ++index) {
        PearsViewPoint next;
        assert(pears_view_point_to_parent(expected, frames[index],
            boundsChain[index], parentFlipped[index], viewFlipped[index],
            &next) == 0);
        expected = next;
    }
    close_to(global.x, expected.x);
    close_to(global.y, expected.y);
    assert(pears_view_point_through_hierarchy(global, frames, boundsChain,
        parentFlipped, viewFlipped, 3, 0, &returned) == 0);
    close_to(returned.x, deep.x);
    close_to(returned.y, deep.y);
    assert(pears_view_point_through_hierarchy(deep, frames, boundsChain,
        parentFlipped, viewFlipped, PEARS_VIEW_COORDINATE_MAX_DEPTH + 1,
        1, &global) != 0);
    boundsChain[1].width = 0;
    assert(pears_view_point_through_hierarchy(deep, frames, boundsChain,
        parentFlipped, viewFlipped, 3, 1, &global) != 0);
    frame = (PearsViewRect){0, 0, 1e308, 1};
    bounds = (PearsViewRect){0, 0, 1e-308, 1};
    assert(pears_view_point_to_parent((PearsViewPoint){1e308, 0}, frame,
                                      bounds, 0, 0, &parent) != 0);
    converted = pears_view_rect_from_corners(
        (PearsViewPoint){NAN, 0}, (PearsViewPoint){0, 0},
        (PearsViewPoint){0, 1}, (PearsViewPoint){1, 1});
    assert(converted.width == 0 && converted.height == 0);

    puts("view coordinates: PASS scale, flip, roundtrip, hierarchy and invalid geometry");
    return 0;
}
