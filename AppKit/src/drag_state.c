// SPDX-License-Identifier: MIT
#include "drag_state.h"

void ns_drag_state_init(NSDragState *state, uint64_t source_mask)
{
    if (state == 0)
        return;
    state->phase = NSDragStateIdle;
    state->target = 0;
    state->source_mask = source_mask;
    state->destination_operation = 0;
    state->prepared = false;
}

uint32_t ns_drag_state_step(NSDragState *state, uint32_t input,
                            uintptr_t hit_target, uint64_t proposed_operation,
                            bool prepare_accepted, bool perform_accepted)
{
    if (state == 0 || state->phase == NSDragStateEnded)
        return NSDragStateCallbackNone;
    if ((input & NSDragStateCancel) != 0) {
        uint32_t callbacks = state->target != 0 ? NSDragStateCallbackExit : 0;
        state->phase = NSDragStateEnded;
        state->target = 0;
        state->prepared = false;
        state->destination_operation = 0;
        return callbacks | NSDragStateCallbackEnd;
    }

    uint32_t callbacks = NSDragStateCallbackNone;
    if (state->target != hit_target) {
        if (state->target != 0)
            callbacks |= NSDragStateCallbackExit;
        state->target = hit_target;
        state->prepared = false;
        state->destination_operation = 0;
        if (hit_target != 0) {
            callbacks |= NSDragStateCallbackEnter;
            state->phase = NSDragStateEntered;
        } else {
            state->phase = NSDragStateTracking;
        }
    } else if (hit_target != 0 && (input & NSDragStatePointerMoved) != 0) {
        callbacks |= NSDragStateCallbackUpdate;
    }
    if (hit_target == 0)
        return callbacks;

    state->destination_operation = proposed_operation & state->source_mask;
    if ((input & NSDragStatePrepareDrop) != 0) {
        callbacks |= NSDragStateCallbackPrepare;
        state->prepared = prepare_accepted &&
            state->destination_operation != 0;
        if (state->prepared)
            state->phase = NSDragStatePrepared;
    }
    if ((input & NSDragStatePerformDrop) != 0 && state->prepared) {
        callbacks |= NSDragStateCallbackPerform | NSDragStateCallbackEnd;
        state->phase = NSDragStateEnded;
        if (!perform_accepted)
            state->destination_operation = 0;
        state->target = 0;
        state->prepared = false;
    }
    return callbacks;
}
