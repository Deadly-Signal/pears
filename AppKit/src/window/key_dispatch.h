// SPDX-License-Identifier: MIT
#pragma once
typedef struct {
    void (*key_down)(void *context, void *event);
    void (*key_up)(void *context, void *event);
    void (*flags_changed)(void *context, void *event);
} PearsKeyCallbacks;
typedef struct {
    void (*mouse_moved)(void *context, void *event);
    void (*scroll_wheel)(void *context, void *event);
    void (*mouse_dragged)(void *context, void *event);
    void (*mouse_down)(void *context, void *event);
    void (*mouse_up)(void *context, void *event);
    void (*right_mouse_down)(void *context, void *event);
    void (*right_mouse_up)(void *context, void *event);
    void (*right_mouse_dragged)(void *context, void *event);
    void (*other_mouse_down)(void *context, void *event);
    void (*other_mouse_up)(void *context, void *event);
    void (*other_mouse_dragged)(void *context, void *event);
} PearsMouseCallbacks;

// Return one if handled by the key dispatcher, zero for unsupported types.
int pears_dispatch_key(unsigned long type, void *context, void *event,
                       const PearsKeyCallbacks *callbacks);
int pears_dispatch_mouse(unsigned long type, void *context, void *event,
                         const PearsMouseCallbacks *callbacks);
