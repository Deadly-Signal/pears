// SPDX-License-Identifier: MIT
#include "../src/window/bitmap_draw.h"
#include <assert.h>
#include <stdio.h>

typedef struct { int step, fail_create, fail_draw, fail_flush; } Fake;
static void *create(void *ctx, const PearsWSBitmap *bitmap)
{
    Fake *fake = ctx;
    assert(fake->step++ == 0);
    return fake->fail_create ? NULL : bitmap->pixels;
}
static int draw(void *ctx, void *graphics)
{
    Fake *fake = ctx;
    assert(fake->step++ == 1);
    // Simulate a view filling one BGRA pixel in the borrowed mapping.
    unsigned char *pixel = graphics;
    pixel[0] = 3; pixel[1] = 2; pixel[2] = 1; pixel[3] = 255;
    return fake->fail_draw;
}
static void destroy(void *ctx, void *graphics)
{
    Fake *fake = ctx;
    assert(graphics && fake->step++ == 2);
}
static int flush(void *ctx)
{
    Fake *fake = ctx;
    assert(fake->step++ == 3);
    return fake->fail_flush;
}
int main(void)
{
    unsigned char pixels[32] = {0};
    PearsWSBitmap bitmap = {pixels, 2, 2, 16};
    PearsBitmapDrawOps ops = {create, draw, destroy, flush};
    Fake fake = {0};
    assert(pears_bitmap_draw(&bitmap, &ops, &fake) == 0 && fake.step == 4);
    assert(pixels[0] == 3 && pixels[1] == 2 && pixels[2] == 1 && pixels[3] == 255);
    fake = (Fake){.fail_draw = 1};
    assert(pears_bitmap_draw(&bitmap, &ops, &fake) == 1 && fake.step == 3);
    fake = (Fake){.fail_create = 1};
    assert(pears_bitmap_draw(&bitmap, &ops, &fake) != 0 && fake.step == 1);
    fake = (Fake){.fail_flush = 1};
    assert(pears_bitmap_draw(&bitmap, &ops, &fake) != 0 && fake.step == 4);
    fake = (Fake){0};
    bitmap.stride = 7;
    assert(pears_bitmap_draw(&bitmap, &ops, &fake) != 0 && fake.step == 0);
    bitmap.stride = 16;
    bitmap.width = 0;
    assert(pears_bitmap_draw(&bitmap, &ops, &fake) != 0 && fake.step == 0);
    puts("bitmap draw: PASS mapped pixels, draw/flush order and failures");
    return 0;
}
