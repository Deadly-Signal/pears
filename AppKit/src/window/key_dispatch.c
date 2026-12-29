// SPDX-License-Identifier: MIT
#include "key_dispatch.h"

int pears_dispatch_key(unsigned long type, void *context, void *event,
                       const PearsKeyCallbacks *callbacks)
{
    if (!event || !callbacks)
        return 0;
    void (*send)(void *, void *) = 0;
    switch (type) {
    case 10: send = callbacks->key_down; break;
    case 11: send = callbacks->key_up; break;
    case 12: send = callbacks->flags_changed; break;
    default: return 0;
    }
    if (!send)
        return 0;
    send(context, event);
    return 1;
}

int pears_dispatch_mouse(unsigned long type, void *context, void *event,
                         const PearsMouseCallbacks *callbacks)
{
    if (!event || !callbacks)
        return 0;
    void (*send)(void *, void *) = 0;
    switch (type) {
    case 5: send = callbacks->mouse_moved; break;
    case 6: send = callbacks->mouse_dragged; break;
    case 1: send = callbacks->mouse_down; break;
    case 2: send = callbacks->mouse_up; break;
    default: return 0;
    }
    if (!send)
        return 0;
    send(context, event);
    return 1;
}
