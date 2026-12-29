// SPDX-License-Identifier: MIT
#include "../src/window/window_transport.h"
#include <assert.h>
#include <stdio.h>

typedef struct {
    int connection, surface_token, buffer_token, stage, fail_bind, fail_destroy;
    int surfaces_destroyed, buffers_destroyed, flushes, focus, polls;
} Fake;
static int connection_id(void *context) { return ((Fake *)context)->connection; }
static int surface_create(void *context, uint32_t window, void **out)
{
    Fake *f = context;
    assert(window == 11 && f->stage++ == 0);
    *out = &f->surface_token;
    return 0;
}
static int buffer_create(void *context, unsigned width, unsigned height, void **out)
{
    Fake *f = context;
    assert(width == 100 && height == 50 && f->stage++ == 1);
    *out = &f->buffer_token;
    return 0;
}
static int bind_surface(void *context, void *surface, void *buffer)
{
    Fake *f = context;
    assert(surface == &f->surface_token && buffer == &f->buffer_token && f->stage++ == 2);
    return f->fail_bind;
}
static int destroy_surface(void *context, void *surface)
{
    Fake *f = context;
    assert(surface == &f->surface_token);
    if (f->fail_destroy)
        return -1;
    f->surfaces_destroyed++;
    return 0;
}
static int destroy_buffer(void *context, void *buffer)
{
    Fake *f = context;
    assert(buffer == &f->buffer_token && f->surfaces_destroyed > f->buffers_destroyed);
    f->buffers_destroyed++;
    return 0;
}
static int flush(void *context, void *surface)
{
    Fake *f = context;
    assert(surface == &f->surface_token);
    f->flushes++;
    return 0;
}
static int set_key(void *context, uint32_t window)
{
    Fake *f = context;
    assert(window == 11);
    f->focus++;
    return 0;
}
static int poll_event(void *context, PearsTransportEvent *event)
{
    Fake *f = context;
    if (f->polls++)
        return 0;
    *event = (PearsTransportEvent){.window = 22, .type = 10, .key_code = 7};
    return 1;
}
int main(void)
{
    PearsTransportOps ops = {connection_id, surface_create, destroy_surface, buffer_create,
                              destroy_buffer, bind_surface, flush, set_key, poll_event};
    Fake fake = {.connection = 42};
    PearsSurface surface = {0};
    assert(pears_surface_create(&surface, &ops, &fake, 41, 11, 100, 50) != 0);
    assert(fake.stage == 0);
    assert(pears_surface_create(&surface, &ops, &fake, 42, 11, 100, 50) == 0);
    assert(pears_surface_flush(&surface) == 0 && fake.flushes == 1);
    assert(pears_transport_set_key(&ops, &fake, 41, 11) != 0 && fake.focus == 0);
    assert(pears_transport_set_key(&ops, &fake, 42, 11) == 0 && fake.focus == 1);
    PearsTransportEvent event = {0};
    assert(pears_transport_poll(&ops, &fake, 42, &event) == 1);
    assert(event.window == 22 && event.type == 10 && event.key_code == 7);
    assert(pears_transport_poll(&ops, &fake, 42, &event) == 0);
    fake.fail_destroy = 1;
    assert(pears_surface_destroy(&surface) != 0 && surface.surface && surface.buffer);
    fake.fail_destroy = 0;
    assert(pears_surface_destroy(&surface) == 0 && !surface.ops);
    assert(fake.surfaces_destroyed == 1 && fake.buffers_destroyed == 1);
    fake.stage = 0;
    fake.fail_bind = 1;
    assert(pears_surface_create(&surface, &ops, &fake, 42, 11, 100, 50) != 0);
    assert(!surface.ops && fake.surfaces_destroyed == 2 && fake.buffers_destroyed == 2);
    puts("window transport: PASS shared identity, surface cleanup, focus and event routing");
    return 0;
}
