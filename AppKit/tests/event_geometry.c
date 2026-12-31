// SPDX-License-Identifier: MIT
#include "../src/window/event_geometry.h"
#include <assert.h>
#include <stdio.h>

int main(void)
{
    assert(pears_event_window_y(100, 0) == 100);
    assert(pears_event_window_y(100, 23) == 77);
    assert(pears_event_window_y(100, 110) == -10);
    assert(pears_event_window_y(100, 23.5) == 76.5);
    puts("event geometry: PASS top-down to window coordinates, including outside");
    return 0;
}
