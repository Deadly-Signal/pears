// SPDX-License-Identifier: MIT
// Small state fixture for cursor image, hotspot, and enter/exit flags.
#import <AppKit/NSCursor.h>

int main(void)
{
    if ([NSCursor contextualMenuCursor] != [NSCursor contextualMenuCursor] ||
        [NSCursor resizeUpDownCursor] != [NSCursor resizeUpDownCursor] ||
        [NSCursor currentSystemCursor] != [NSCursor currentCursor])
        return 22;

    NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(16, 16)];
    NSCursor *cursor = [[NSCursor alloc] initWithImage:image
                                                hotSpot:NSMakePoint(3, 5)];
    if (cursor.image != image || cursor.hotSpot.x != 3 || cursor.hotSpot.y != 5)
        return 1;

    [NSCursor unhide];
    [NSCursor hide];
    [NSCursor hide];
    if (![NSCursor _isHidden])
        return 12;
    [NSCursor unhide];
    if (![NSCursor _isHidden])
        return 13;
    [NSCursor unhide];
    if ([NSCursor _isHidden])
        return 14;
    [NSCursor setHiddenUntilMouseMoves:1];
    if (![NSCursor _isHidden])
        return 15;
    [NSCursor _markMouseMoved];
    if ([NSCursor _isHidden])
        return 17;
    [NSCursor setHiddenUntilMouseMoves:1];
    [NSCursor setHiddenUntilMouseMoves:0];
    if ([NSCursor _isHidden])
        return 16;

    [cursor setOnMouseEntered:1];
    [cursor setOnMouseExited:1];
    if (!cursor.isSetOnMouseEntered || !cursor.isSetOnMouseExited)
        return 2;

    NSCursor *base = [NSCursor arrowCursor];
    [base set];
    [cursor setOnMouseEntered:0];
    [cursor mouseEntered:nil];
    if (NSCursor.currentCursor != base)
        return 18;
    [cursor setOnMouseEntered:1];
    [cursor mouseEntered:nil];
    if (NSCursor.currentCursor != cursor)
        return 19;
    [base set];
    [cursor setOnMouseExited:0];
    [cursor mouseExited:nil];
    if (NSCursor.currentCursor != base)
        return 20;
    [cursor setOnMouseExited:1];
    [cursor mouseExited:nil];
    if (NSCursor.currentCursor != cursor)
        return 21;

    [cursor push];
    if (NSCursor.currentCursor != cursor)
        return 3;
    [NSCursor pop];
    if (NSCursor.currentCursor != [NSCursor arrowCursor])
        return 4;

    [base set];
    if ([cursor forceSet] != cursor || NSCursor.currentCursor != base)
        return 10;
    if ([base forceSet] != base || NSCursor.currentCursor != base)
        return 11;
    [cursor push];
    if (NSCursor.currentCursor != cursor)
        return 5;
    [cursor pop];
    if (NSCursor.currentCursor != base)
        return 6;

    [NSCursor pop];
    if (NSCursor.currentCursor != base)
        return 7;

    [cursor push];
    [cursor push];
    [cursor pop];
    if (NSCursor.currentCursor != cursor)
        return 8;
    [cursor pop];
    if (NSCursor.currentCursor != base)
        return 9;
    return 0;
}
