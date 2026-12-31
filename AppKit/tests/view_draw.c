// SPDX-License-Identifier: MIT
#include "../src/window/view_draw.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>
#include <string.h>

typedef struct View View;
struct View {
    const char *name;
    PearsViewRect frame, bounds;
    int flipped, hidden;
    View *first, *next;
};
typedef struct { double x, y, sx, sy, left, bottom, right, top; } State;
typedef struct {
    int depth, draws;
    int draw_result;
    char order[16];
    double tx[8], ty[8], sx[8], sy[8];
    int clips;
    State state, stack[16], drawn[8];
} Fake;

static void *first_child(void *ctx, void *view) { (void)ctx; return ((View *)view)->first; }
static void *next_sibling(void *ctx, void *view) { (void)ctx; return ((View *)view)->next; }
static PearsViewRect frame(void *ctx, void *view) { (void)ctx; return ((View *)view)->frame; }
static PearsViewRect bounds(void *ctx, void *view) { (void)ctx; return ((View *)view)->bounds; }
static int is_flipped(void *ctx, void *view) { (void)ctx; return ((View *)view)->flipped; }
static int is_hidden(void *ctx, void *view) { (void)ctx; return ((View *)view)->hidden; }
static int clips_to_bounds(void *ctx, void *view)
{ (void)ctx; return ((View *)view)->name[0] == 'p'; }
static void save(void *ctx) { Fake *f = ctx; f->stack[f->depth++] = f->state; }
static void restore(void *ctx) { Fake *f = ctx; f->state = f->stack[--f->depth]; }
static void clip(void *ctx, PearsViewRect rect)
{
    Fake *f = ctx;
    f->clips++;
    double l = f->state.x + rect.x * f->state.sx;
    double b = f->state.y + rect.y * f->state.sy;
    double r = l + rect.width * f->state.sx;
    double t = b + rect.height * f->state.sy;
    if (l > r) { double tmp = l; l = r; r = tmp; }
    if (b > t) { double tmp = b; b = t; t = tmp; }
    if (l > f->state.left) f->state.left = l;
    if (b > f->state.bottom) f->state.bottom = b;
    if (r < f->state.right) f->state.right = r;
    if (t < f->state.top) f->state.top = t;
}
static void transform(void *ctx, PearsViewRect frame, PearsViewRect bounds, int root,
                      int parent_flipped, int view_flipped)
{
    Fake *fake = ctx;
    double sx = root ? 1 : frame.width / bounds.width;
    double sy = root ? (view_flipped ? -1 : 1) : (parent_flipped != view_flipped ? -1 : 1) *
                                  frame.height / bounds.height;
    fake->sx[fake->draws] = sx;
    fake->sy[fake->draws] = sy;
    fake->tx[fake->draws] = (root ? 0 : frame.x) - bounds.x * sx;
    fake->ty[fake->draws] = (root ? (view_flipped ? bounds.height : 0) : frame.y +
        (parent_flipped != view_flipped ? frame.height : 0)) - bounds.y * sy;
    fake->state.x += fake->state.sx * fake->tx[fake->draws];
    fake->state.y += fake->state.sy * fake->ty[fake->draws];
    fake->state.sx *= sx;
    fake->state.sy *= sy;
}
static int draw(void *ctx, void *view)
{
    Fake *fake = ctx;
    fake->drawn[fake->draws] = fake->state;
    fake->order[fake->draws++] = ((View *)view)->name[0];
    return fake->draw_result;
}
static double alpha(void *ctx, void *view) { (void)ctx; (void)view; return 0.5; }
static double invalid_alpha(void *ctx, void *view)
{ (void)ctx; (void)view; return NAN; }
static void set_alpha(void *ctx, double value) { (void)ctx; (void)value; }

int main(void)
{
    View root = {"root", {0, 0, 100, 100}, {0, 0, 100, 100}, 0, 0, 0, 0};
    View parent = {"parent", {10, 20, 60, 60}, {0, 0, 50, 50}, 0, 0, 0, 0};
    View nested = {"nested", {45, 40, 20, 20}, {1, 2, 10, 10}, 0, 0, 0, 0};
    View sibling = {"sibling", {70, 5, 10, 10}, {0, 0, 10, 10}, 0, 0, 0, 0};
    root.first = &parent;
    parent.first = &nested;
    parent.next = &sibling;

    Fake fake = {0};
    fake.state = (State){0, 0, 1, 1, -1000, -1000, 1000, 1000};
    PearsViewDrawOps ops = {
        .first_child = first_child, .next_sibling = next_sibling,
        .frame = frame, .bounds = bounds, .is_flipped = is_flipped,
        .draw = draw, .save = save, .restore = restore,
        .clip = clip, .transform = transform
    };
    assert(pears_view_draw(&fake, &root, &ops) == 0);
    assert(fake.depth == 0 && fake.draws == 4);
    assert(fake.order[0] == 'r' && fake.order[1] == 'p' &&
           fake.order[2] == 'n' && fake.order[3] == 's');
    assert(fake.tx[1] == 10 && fake.ty[1] == 20);
    assert(fake.tx[2] == 43 && fake.ty[2] == 36 && fake.sx[2] == 2 && fake.sy[2] == 2);
    assert(fake.tx[3] == 70 && fake.ty[3] == 5);
    assert(fake.clips == 4);
    // The nested view extends outside its parent's bounds; the sibling does not
    // inherit that clip or transform.
    assert(fake.drawn[2].left == 64 && fake.drawn[2].bottom == 68);
    assert(fake.drawn[2].right == 88 && fake.drawn[2].top == 92);
    assert(fake.drawn[3].left == 70 && fake.drawn[3].right == 80);
    // A clipping parent constrains descendants, while a non-clipping parent
    // allows them to extend beyond its bounds.
    ops.clips_to_bounds = clips_to_bounds;
    fake = (Fake){0};
    fake.state = (State){0, 0, 1, 1, -1000, -1000, 1000, 1000};
    assert(pears_view_draw(&fake, &root, &ops) == 0);
    assert(fake.drawn[2].left == 64 && fake.drawn[2].bottom == 68);
    assert(fake.drawn[2].right == 70 && fake.drawn[2].top == 80);
    ops.clips_to_bounds = 0;
    parent.frame.width = 0;
    fake = (Fake){0};
    fake.state = (State){0, 0, 1, 1, -1000, -1000, 1000, 1000};
    assert(pears_view_draw(&fake, &root, &ops) == 0);
    assert(fake.draws == 2 && fake.order[1] == 's' && fake.depth == 0);
    // Flipped child of an unflipped root: y maps from top-down child space
    // into the parent's y-up frame, and its local clip is transformed too.
    parent.frame = (PearsViewRect){10, 20, 60, 60};
    parent.flipped = 1;
    nested.frame = (PearsViewRect){5, 6, 20, 20};
    parent.first = &nested;
    parent.next = 0;
    fake = (Fake){0};
    fake.state = (State){0, 0, 1, 1, -1000, -1000, 1000, 1000};
    assert(pears_view_draw(&fake, &root, &ops) == 0);
    assert(fake.draws == 3 && fake.clips == 3);
    assert(fabs(fake.sy[1] + 1.2) < 0.00001 && fake.ty[1] == 80);
    assert(fake.sy[2] == -2 && fake.ty[2] == 30);
    // Flipped child in a flipped parent preserves axis direction.
    nested.flipped = 1;
    fake = (Fake){0};
    fake.state = (State){0, 0, 1, 1, -1000, -1000, 1000, 1000};
    assert(pears_view_draw(&fake, &root, &ops) == 0);
    assert(fake.sy[2] == 2);
    root.flipped = 1;
    fake = (Fake){0};
    fake.state = (State){0, 0, 1, 1, -1000, -1000, 1000, 1000};
    assert(pears_view_draw(&fake, &root, &ops) == 0);
    assert(fake.sy[0] == -1 && fake.ty[0] == 100);
    ops.is_hidden = is_hidden;
    parent.hidden = 1;
    fake = (Fake){0};
    fake.state = (State){0, 0, 1, 1, -1000, -1000, 1000, 1000};
    assert(pears_view_draw(&fake, &root, &ops) == 0);
    assert(fake.draws == 1 && fake.order[0] == 'r' && fake.depth == 0);
    parent.hidden = 0;
    parent.first = &root; /* Malformed cycle must fail instead of recursing forever. */
    fake = (Fake){0};
    fake.state = (State){0, 0, 1, 1, -1000, -1000, 1000, 1000};
    assert(pears_view_draw(&fake, &root, &ops) != 0);
    assert(fake.depth == 0);
    parent.first = &nested;
    PearsViewRect clipped = pears_view_rect_intersection(
        (PearsViewRect){-2, 3, 8, 6}, (PearsViewRect){1, 5, 10, 4});
    assert(clipped.x == 1 && clipped.y == 5 && clipped.width == 5 && clipped.height == 4);
    clipped = pears_view_rect_intersection(
        (PearsViewRect){0, 0, NAN, 2}, (PearsViewRect){0, 0, 1, 1});
    assert(clipped.width == 0 && clipped.height == 0);
    // Alpha is applied through the optional state hooks; draw errors unwind
    // every saved graphics state and are returned to the caller.
    ops.alpha = alpha;
    ops.set_alpha = set_alpha;
    fake = (Fake){0};
    fake.state = (State){0, 0, 1, 1, -1000, -1000, 1000, 1000};
    fake.draw_result = 7;
    assert(pears_view_draw(&fake, &root, &ops) == 7);
    assert(fake.depth == 0);
    ops.alpha = invalid_alpha;
    fake = (Fake){0};
    fake.state = (State){0, 0, 1, 1, -1000, -1000, 1000, 1000};
    assert(pears_view_draw(&fake, &root, &ops) == -1);
    assert(fake.draws == 0 && fake.depth == 0);
    ops.alpha = 0;
    ops.set_alpha = 0;
    puts("view draw: PASS nested transforms, clipping, hidden views, sibling order");
    return 0;
}
