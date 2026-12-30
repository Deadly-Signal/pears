// SPDX-License-Identifier: MIT
#import <AppKit/NSGraphics.h>
#include <assert.h>

int main(void)
{
    NSRect input = NSMakeRect(10, 20, 30, 40);
    NSRect slice = NSZeroRect;
    NSRect remainder = NSZeroRect;

    NSDivideRect(input, &slice, &remainder, 5, (NSRectEdge)99);
    assert(slice.origin.x == 10 && slice.origin.y == 55);
    assert(slice.size.width == 30 && slice.size.height == 5);
    assert(remainder.origin.x == 10 && remainder.origin.y == 20);
    assert(remainder.size.width == 30 && remainder.size.height == 35);

    NSDivideRect(input, &slice, &remainder, -5, NSMinXEdge);
    assert(slice.origin.x == 10 && slice.size.width == -5);
    assert(remainder.origin.x == 5 && remainder.size.width == 35);

    NSDivideRect(input, NULL, &remainder, 5, NSMinYEdge);
    assert(remainder.origin.y == 25 && remainder.size.height == 35);
    NSDivideRect(input, &slice, NULL, 5, NSMaxXEdge);
    assert(slice.origin.x == 35 && slice.size.width == 5);

    return 0;
}
