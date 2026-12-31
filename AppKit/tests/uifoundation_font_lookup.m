// SPDX-License-Identifier: MIT
// Link-time fixture: NSFont is provided by the UIFoundation reexport.
#import <AppKit/NSFont.h>

int main(void)
{
    NSFont *font = [NSFont systemFontOfSize:13.0];
    return font == nil || font.pointSize != 13.0;
}
