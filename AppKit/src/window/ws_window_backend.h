// SPDX-License-Identifier: MIT
#pragma once
#include "window_backend.h"
#include <ws_client.h>

// Both accessors use the same lazily opened process connection. The current
// implementation is single-threaded and intentionally keeps it until exit.
const PearsWindowBackend *pears_ws_window_backend(void);
ws_conn *pears_ws_shared_connection(void);
// Send one of the WindowServer's standard cursor shape identifiers.
int pears_ws_set_cursor_shape(int shape);
