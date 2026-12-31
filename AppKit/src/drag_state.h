// SPDX-License-Identifier: MIT
#pragma once

#include <stdbool.h>
#include <stdint.h>

typedef enum {
    NSDragStateIdle = 0,
    NSDragStateTracking,
    NSDragStateEntered,
    NSDragStatePrepared,
    NSDragStateEnded
} NSDragStatePhase;

typedef enum {
    NSDragStatePointerMoved = 1u << 0,
    NSDragStateTargetChanged = 1u << 1,
    NSDragStatePrepareDrop = 1u << 2,
    NSDragStatePerformDrop = 1u << 3,
    NSDragStateCancel = 1u << 4
} NSDragStateInput;

typedef enum {
    NSDragStateCallbackNone = 0,
    NSDragStateCallbackEnter = 1u << 0,
    NSDragStateCallbackUpdate = 1u << 1,
    NSDragStateCallbackExit = 1u << 2,
    NSDragStateCallbackPrepare = 1u << 3,
    NSDragStateCallbackPerform = 1u << 4,
    NSDragStateCallbackEnd = 1u << 5
} NSDragStateCallback;

typedef struct {
    NSDragStatePhase phase;
    uintptr_t target;
    uint64_t source_mask;
    uint64_t destination_operation;
    bool prepared;
} NSDragState;

void ns_drag_state_init(NSDragState *state, uint64_t source_mask);
uint32_t ns_drag_state_step(NSDragState *state, uint32_t input,
                            uintptr_t hit_target, uint64_t proposed_operation,
                            bool prepare_accepted, bool perform_accepted);
