// SPDX-License-Identifier: MIT
#pragma once
typedef struct {
    void (*key_down)(void *context, void *event);
    void (*key_up)(void *context, void *event);
    void (*flags_changed)(void *context, void *event);
} PearsKeyCallbacks;

// Return one if handled by the key dispatcher, zero for unsupported types.
int pears_dispatch_key(unsigned long type, void *context, void *event,
                       const PearsKeyCallbacks *callbacks);
