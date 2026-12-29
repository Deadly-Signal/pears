// SPDX-License-Identifier: MIT
#pragma once
#include <stdint.h>

// Main-thread-only registry. The Objective-C owner unregisters before death.
uint64_t pears_window_register_events(uint32_t window, void *owner);
void pears_window_unregister_events(uint64_t token);
// Returns 1 for an event, 0 for an empty queue, or -1 on error.
int pears_window_poll_event(void);
