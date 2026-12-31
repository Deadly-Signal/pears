// SPDX-License-Identifier: MIT
#include "../src/window/ws_transport.h"
#include "../src/window/event_router.h"
#include "../src/window/key_dispatch.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>

struct ws_conn { int unused; };
static struct ws_conn fake_connection;
static ws_surface fake_pixels;
static uint8_t pixel_bytes[80 * 40 * 4 + 16];
static int released, removed, flushed, keyed, event_ready, event_type = WS_EV_KEY_DOWN;
static int event_x = 0, event_y = 0, event_buttons = 0;
static int event_delta_x = 0, event_delta_y = 0, event_continuous = 0;
static uint32_t event_flags = 0;
static int received;
static void assert_legacy_metadata(const PearsTransportEvent *event)
{
    assert(event->metadata_version == 0 && event->reserved == 0 &&
           event->phase == 0 && event->momentum_phase == 0 &&
           event->coalescing_count == 0 && event->event_number == 0 &&
           event->click_count == 0);
}
static void key_down(void *context, void *event)
{
    assert(context == &received);
    assert(((PearsRoutedEvent *)event)->key_code == 12);
    received++;
}
static void route_key(void *context, const PearsRoutedEvent *event)
{
    PearsKeyCallbacks callbacks = {key_down, NULL, NULL};
    (void)pears_dispatch_key(event->type, context, (void *)event, &callbacks);
}

int ws_conn_id(ws_conn *connection) { return connection == &fake_connection ? 42 : -1; }
int ws_surface_add(ws_conn *c, ws_win *w, uint32_t *sid)
{ assert(c == &fake_connection && w->id == 9); *sid = 17; return 0; }
int ws_surface_remove(ws_conn *c, ws_win *w, uint32_t sid)
{ assert(c == &fake_connection && w->id == 9 && sid == 17); removed++; return 0; }
int ws_cbuf_create(ws_conn *c, int w, int h, ws_cbuf *out)
{
    assert(c == &fake_connection && w == 80 && h == 40);
    memset(out, 0, sizeof(*out));
    out->id = 23;
    out->buf.fourcc = WS_FOURCC_ARGB8888;
    fake_pixels = (ws_surface){.w = w, .h = h, .stride = sizeof(pixel_bytes) / 40,
                               .px = pixel_bytes};
    out->buf.cpu = &fake_pixels;
    return 0;
}
int ws_cbuf_release(ws_conn *c, ws_cbuf *buffer)
{
    assert(c == &fake_connection && buffer->id == 23);
    buffer->id = 0; // model ws_cbuf_release's destructive failure semantics
    released++;
    return -1;
}
int ws_surface_bind_buffer(ws_conn *c, ws_win *w, uint32_t sid, const ws_cbuf *b)
{ assert(c == &fake_connection && w->id == 9 && sid == 17 && b->id == 23); return 0; }
int ws_surface_flush(ws_conn *c, ws_win *w, uint32_t sid, const ws_rect *dirty)
{ assert(c == &fake_connection && w->id == 9 && sid == 17 && !dirty); flushed++; return 0; }
int ws_win_set_key(ws_conn *c, ws_win *w)
{ assert(c == &fake_connection && w->id == 9); keyed++; return 0; }
int ws_conn_next_pushed_event(ws_conn *c, int timeout, ws_event *out)
{
    assert(c == &fake_connection && timeout == 0);
    if (!event_ready) return 0;
    event_ready = 0;
    *out = (ws_event){.type = event_type, .wid = 9, .key = 12,
                      .x = event_x, .y = event_y, .buttons = event_buttons,
                      .dx = event_delta_x, .dy = event_delta_y,
                      .continuous = event_continuous, .flags = event_flags};
    return 1;
}

int main(void)
{
    PearsWSTransport transport;
    pears_ws_transport_init(&transport, &fake_connection);
    const PearsTransportOps *ops = pears_ws_transport_ops();
    assert(ops && ops->connection_id(&transport) == 42);
    PearsSurface surface = {0};
    assert(pears_surface_create(&surface, ops, &transport, 42, 9, 80, 40) == 0);
    PearsWSBitmap bitmap = {0};
    assert(pears_ws_surface_bitmap(&surface, &bitmap) == 0);
    assert(bitmap.pixels == pixel_bytes && bitmap.width == 80 && bitmap.height == 40);
    assert(pears_ws_surface_pixel(&surface, 79, 39) ==
           pixel_bytes + (size_t)39 * fake_pixels.stride + (size_t)79 * 4);
    assert(pears_ws_surface_pixel(&surface, 80, 0) == NULL);
    assert(pears_ws_surface_pixel(&surface, 0, 40) == NULL);
    assert(pears_ws_surface_pixel(NULL, 0, 0) == NULL);
    fake_pixels.stride = 1;
    assert(pears_ws_surface_pixel(&surface, 0, 0) == NULL);
    fake_pixels.stride = sizeof(pixel_bytes) / fake_pixels.h;
    assert(pears_surface_flush(&surface) == 0 && flushed == 1);
    assert(pears_transport_set_key(ops, &transport, 42, 9) == 0 && keyed == 1);
    event_ready = 1;
    PearsTransportEvent event = {
        .metadata_version = UINT16_MAX, .reserved = UINT16_MAX,
        .phase = UINT64_MAX, .momentum_phase = UINT64_MAX,
        .coalescing_count = UINT32_MAX, .event_number = INT32_MAX,
        .click_count = INT32_MAX
    };
    assert(pears_transport_poll(ops, &transport, 42, &event) == 1);
    assert(event.window == 9 && event.type == 10 && event.key_code == 12);
    assert(event.x == 0 && event.y == 0);
    assert_legacy_metadata(&event);
    event_ready = 1;
    event_type = WS_EV_SCROLL;
    event_delta_x = 6;
    event_delta_y = -9;
    event_continuous = 1;
    event_flags = 1U << 17;
    assert(pears_transport_poll(ops, &transport, 42, &event) == 1);
    assert(event.type == 22 && event.delta_x == 6 && event.delta_y == -9 &&
           event.precise_scrolling && event.modifier_flags == (1U << 17));
    assert_legacy_metadata(&event);
    event_delta_x = event_delta_y = event_continuous = 0;
    event_flags = 0;
    event_ready = 1;
    event_type = WS_EV_KEY_DOWN;
    assert(pears_transport_poll(ops, &transport, 42, &event) == 1);
    PearsEventRouter *router = pears_event_router_create();
    assert(router && pears_event_router_add(router, 9, route_key, &received));
    PearsRoutedEvent routed = {.window = event.window, .type = event.type, .key_code = event.key_code};
    assert(pears_event_router_route(router, &routed) == 1 && received == 1);
    event_ready = 1;
    event_type = WS_EV_TRACK_ENTER;
    assert(pears_transport_poll(ops, &transport, 42, &event) == 1);
    assert(event.window == 9 && event.type == 8 && event.tracking_number == 12);
    event_type = WS_EV_TRACK_EXIT;
    event_x = 2;
    event_y = 3;
    event_delta_y = -2;
    event_ready = 1;
    assert(pears_transport_poll(ops, &transport, 42, &event) == 1);
    assert(event.type == 9 &&
           (uint64_t)event.tracking_number == UINT64_C(0xfffffffe0000000c));
    event_delta_y = 0;
    event_type = WS_EV_MOUSE_DOWN;
    event_x = 31;
    event_y = 17;
    event_buttons = 1;
    event_ready = 1;
    assert(pears_transport_poll(ops, &transport, 42, &event) == 1);
    assert(event.window == 9 && event.type == 1);
    assert(event.x == 31 && event.y == 17 && event.button == 0);
    assert_legacy_metadata(&event);
    event_buttons = 3;
    event_ready = 1;
    assert(pears_transport_poll(ops, &transport, 42, &event) == 1);
    assert(event.type == 3 && event.button == 1);
    event_type = WS_EV_MOUSE_MOVE;
    event_x = -4;
    event_y = 102;
    event_buttons = 0;
    event_ready = 1;
    assert(pears_transport_poll(ops, &transport, 42, &event) == 1);
    assert(event.type == 5 && event.x == -4 && event.y == 102);
    event_type = WS_EV_MOUSE_MOVE;
    event_buttons = 1;
    event_ready = 1;
    assert(pears_transport_poll(ops, &transport, 42, &event) == 1);
    assert(event.type == 6);
    event_type = WS_EV_MOUSE_UP;
    event_buttons = 1;
    event_ready = 1;
    assert(pears_transport_poll(ops, &transport, 42, &event) == 1);
    assert(event.type == 4 && event.button == 1);
    event_buttons = 0;
    event_ready = 1;
    assert(pears_transport_poll(ops, &transport, 42, &event) == 1);
    assert(event.type == 2 && event.button == 0);
    pears_event_router_destroy(router);
    assert(pears_surface_destroy(&surface) == 0);
    assert(released == 1 && removed == 1 && surface.ops == NULL);
    puts("ws transport: PASS surface, mapped pixels, key, event, and destructive release");
    return 0;
}
