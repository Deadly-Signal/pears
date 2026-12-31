// SPDX-License-Identifier: MIT
#include "bitmap_draw.h"
#include <stdint.h>

int pears_bitmap_draw(const PearsWSBitmap *bitmap, const PearsBitmapDrawOps *ops, void *context)
{
    if (!bitmap || !bitmap->pixels || !bitmap->width || !bitmap->height ||
        bitmap->width > SIZE_MAX / 4 || bitmap->stride < bitmap->width * 4 ||
        bitmap->height > SIZE_MAX / bitmap->stride || !ops || !ops->create_context ||
        !ops->draw || !ops->destroy_context || !ops->flush)
        return -1;
    void *graphics = ops->create_context(context, bitmap);
    if (!graphics)
        return -1;
    int result = ops->draw(context, graphics);
    ops->destroy_context(context, graphics);
    if (result != 0)
        return result;
    return ops->flush(context);
}
