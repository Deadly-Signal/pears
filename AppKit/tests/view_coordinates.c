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
    puts("view coordinates: PASS scale, flip, roundtrip and invalid geometry");
    return 0;
}
