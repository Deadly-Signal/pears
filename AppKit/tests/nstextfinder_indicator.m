// SPDX-License-Identifier: MIT
#import <AppKit/NSFindIndicator.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSValue.h>

int main(void)
{
    NSFindIndicator *indicator = [[NSFindIndicator alloc] init];
    if (indicator.isVisible) return 1;
    indicator.rects = @[[NSValue valueWithRect:NSMakeRect(4.0, 6.0, 10.0, 8.0)]];
    [indicator updateWithRects:indicator.rects];
    if (!indicator.isVisible || indicator.rects.count != 1) return 2;
    [indicator dissolve];
    if (indicator.isVisible) return 3;
    [NSFindIndicator beginDrawing];
    if (![NSFindIndicator isDrawing]) return 4;
    [NSFindIndicator endDrawing];
    return [NSFindIndicator isDrawing] ? 5 : 0;
}
