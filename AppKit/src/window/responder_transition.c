// SPDX-License-Identifier: MIT
#include "responder_transition.h"

int pears_responder_transition(void *context, const PearsResponderCallbacks *callbacks,
                               void *window, void *current, void *requested,
                               void **selected)
{
    if (!callbacks || !callbacks->resign || !callbacks->become || !window || !selected)
        return 0;
    if (!current)
        current = window;
    if (requested == current) {
        *selected = current;
        return 1;
    }
    if (!callbacks->resign(context, current)) {
        *selected = current;
        return 0;
    }
    *selected = requested && callbacks->become(context, requested) ? requested : window;
    return 1;
}
