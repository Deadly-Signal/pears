// SPDX-License-Identifier: MIT
#include "../src/window/key_dispatch.h"
#include <assert.h>
#include <stdio.h>

typedef struct { int down, up, flags; void *event; } Receiver;
static void down(void *context, void *event) { Receiver *r = context; r->down++; r->event = event; }
static void up(void *context, void *event) { Receiver *r = context; r->up++; r->event = event; }
static void flags(void *context, void *event) { Receiver *r = context; r->flags++; r->event = event; }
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
    assert(receiver.down == 1 && receiver.up == 1 && receiver.flags == 1 && receiver.event == &event);
    PearsMouseCallbacks mouse = {
        .mouse_moved = flags, .mouse_dragged = down, .mouse_up = up
    };
    assert(pears_dispatch_mouse(5, &receiver, &event, &mouse));
    assert(!pears_dispatch_mouse(10, &receiver, &event, &mouse));
    assert(receiver.flags == 2);
    puts("event dispatch: PASS key, mouse move and unsupported events");
    return 0;
}
