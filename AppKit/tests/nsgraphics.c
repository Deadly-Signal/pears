// SPDX-License-Identifier: MIT
#include <AppKit/NSGraphics.h>
#include <assert.h>

int main(void)
{
    NSRect standardized = NSStandardizeRect(NSMakeRect(8, 7, -5, -3));
    assert(standardized.origin.x == 3 && standardized.origin.y == 4);
    assert(standardized.size.width == 5 && standardized.size.height == 3);

    NSRect slice = NSZeroRect;
    NSRect remainder = NSZeroRect;
    NSDivideRect(NSMakeRect(10, 20, 30, 40), &slice, &remainder, 50, NSMinXEdge);
    assert(slice.origin.x == 10 && slice.size.width == 30);
    assert(remainder.origin.x == 40 && remainder.size.width == 0);
    NSDivideRect(NSMakeRect(10, 20, 30, 40), &slice, &remainder, 5,
                 (NSRectEdge)99);
    assert(slice.size.width == 0 && slice.size.height == 0);
    assert(remainder.origin.x == 10 && remainder.origin.y == 20 &&
           remainder.size.width == 30 && remainder.size.height == 40);
    return 0;
}
