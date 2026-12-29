// SPDX-License-Identifier: MIT
#pragma once

typedef struct {
    int (*resign)(void *context, void *responder);
    int (*become)(void *context, void *responder);
} PearsResponderCallbacks;

// Selects the window itself on nil request or rejected become. No ownership
// is transferred; callers must keep the responder objects alive during calls.
int pears_responder_transition(void *context, const PearsResponderCallbacks *callbacks,
                               void *window, void *current, void *requested,
                               void **selected);
