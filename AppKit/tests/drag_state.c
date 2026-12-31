// SPDX-License-Identifier: MIT
#include "../src/drag_state.h"

#include <assert.h>

int main(void)
{
    NSDragState state;
    ns_drag_state_init(&state, 0x11);
    assert(ns_drag_state_step(&state, NSDragStatePointerMoved, 7, 0x10,
        false, false) == NSDragStateCallbackEnter);
    assert(state.destination_operation == 0x10);
    assert(ns_drag_state_step(&state, NSDragStatePointerMoved, 7, 0x01,
        false, false) == NSDragStateCallbackUpdate);
    assert(ns_drag_state_step(&state, NSDragStateTargetChanged, 9, 0x10,
        false, false) == (NSDragStateCallbackExit | NSDragStateCallbackEnter));
    assert(ns_drag_state_step(&state, NSDragStatePrepareDrop, 9, 0x10,
        true, true) == NSDragStateCallbackPrepare);
    assert(state.phase == NSDragStatePrepared && state.prepared);
    assert(ns_drag_state_step(&state, NSDragStatePerformDrop, 9, 0x10,
        true, true) == (NSDragStateCallbackPerform | NSDragStateCallbackEnd));
    assert(state.phase == NSDragStateEnded);
    assert(ns_drag_state_step(&state, NSDragStateCancel, 0, 0, false, false) ==
        NSDragStateCallbackNone);

    ns_drag_state_init(&state, 0x1);
    (void)ns_drag_state_step(&state, 0, 3, 0x1, false, false);
    assert(ns_drag_state_step(&state, NSDragStateCancel, 3, 0, false, false) ==
        (NSDragStateCallbackExit | NSDragStateCallbackEnd));
    return 0;
}
