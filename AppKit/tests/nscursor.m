// SPDX-License-Identifier: MIT
// Small state fixture for cursor image, hotspot, and enter/exit flags.
#import <AppKit/NSCursor.h>

int main(void)
{
    NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(16, 16)];
    NSCursor *cursor = [[NSCursor alloc] initWithImage:image
                                                hotSpot:NSMakePoint(3, 5)];
    if (cursor.image != image || cursor.hotSpot.x != 3 || cursor.hotSpot.y != 5)
        return 1;

    [cursor setOnMouseEntered:1];
    [cursor setOnMouseExited:1];
    if (!cursor.isSetOnMouseEntered || !cursor.isSetOnMouseExited)
        return 2;

    [cursor push];
    if (NSCursor.currentCursor != cursor)
        return 3;
    [cursor pop];
    return 0;
}
