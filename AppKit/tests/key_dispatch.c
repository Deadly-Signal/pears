// SPDX-License-Identifier: MIT
#include "../src/window/key_dispatch.h"
#include <assert.h>
#include <stdio.h>

typedef struct { int down, up, flags, scroll; void *event; } Receiver;
static void down(void *context, void *event) { Receiver *r = context; r->down++; r->event = event; }
static void up(void *context, void *event) { Receiver *r = context; r->up++; r->event = event; }
static void flags(void *context, void *event) { Receiver *r = context; r->flags++; r->event = event; }
static void scroll(void *context, void *event) { Receiver *r = context; r->scroll++; r->event = event; }
int main(void)
{
    PearsKeyCallbacks callbacks = {down, up, flags};
    Receiver receiver = {0};
    int event = 1;
    assert(pears_dispatch_key(10, &receiver, &event, &callbacks));
    assert(pears_dispatch_key(11, &receiver, &event, &callbacks));
    assert(pears_dispatch_key(12, &receiver, &event, &callbacks));
    assert(!pears_dispatch_key(9, &receiver, &event, &callbacks));
    assert(!pears_dispatch_key(10, &receiver, NULL, &callbacks));
    assert(!pears_dispatch_key(10, &receiver, &event, NULL));
    PearsKeyCallbacks incomplete = {0};
    assert(!pears_dispatch_key(10, &receiver, &event, &incomplete));
    assert(receiver.down == 1 && receiver.up == 1 && receiver.flags == 1 && receiver.event == &event);
    PearsMouseCallbacks mouse = {
        .mouse_moved = flags, .mouse_dragged = down,
        .scroll_wheel = scroll,
        .mouse_down = up, .mouse_up = down,
        .right_mouse_down = up, .right_mouse_up = flags,
        .right_mouse_dragged = up
    };
    assert(pears_dispatch_mouse(5, &receiver, &event, &mouse));
    assert(pears_dispatch_mouse(22, &receiver, &event, &mouse));
    assert(pears_dispatch_mouse(6, &receiver, &event, &mouse));
    assert(pears_dispatch_mouse(1, &receiver, &event, &mouse));
    assert(pears_dispatch_mouse(2, &receiver, &event, &mouse));
    assert(pears_dispatch_mouse(3, &receiver, &event, &mouse));
    assert(pears_dispatch_mouse(4, &receiver, &event, &mouse));
    assert(pears_dispatch_mouse(7, &receiver, &event, &mouse));
    assert(!pears_dispatch_mouse(10, &receiver, &event, &mouse));
    assert(!pears_dispatch_mouse(5, &receiver, &event, NULL));
    assert(receiver.flags == 3 && receiver.down == 3 && receiver.up == 4 &&
           receiver.scroll == 1);
    puts("event dispatch: PASS key, pointer, and scroll transitions");
    return 0;
}
