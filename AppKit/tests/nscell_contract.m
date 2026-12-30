// SPDX-License-Identifier: MIT
#import <AppKit/NSCell.h>
#import <AppKit/NSImage.h>

int main(void)
{
    NSCell *cell = [[NSCell alloc] initTextCell:@"Caption"];
    NSRect bounds = NSMakeRect(10.0, 20.0, 100.0, 24.0);
    if (!cell.isAccessibilityElement ||
        ![cell.accessibilityTitle isEqualToString:@"Caption"] ||
        ![cell.accessibilityValue isEqual:@"Caption"]) return 1;

    cell.focusRingType = 2;
    cell.showsFirstResponder = YES;
    cell.refusesFirstResponder = YES;
    if (cell.focusRingType != 2 || !cell.showsFirstResponder ||
        !cell.refusesFirstResponder) return 1;
    cell.focusRingType = 7;
    if (cell.focusRingType != 0) return 1;

    cell.bezeled = YES;
    NSRect drawing = [cell drawingRectForBounds:bounds];
    if (drawing.origin.x != 11.0 || drawing.origin.y != 21.0 ||
        drawing.size.width != 98.0 || drawing.size.height != 22.0) return 1;

    NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(12.0, 10.0)];
    cell.image = image;
    NSRect imageRect = [cell imageRectForBounds:bounds];
    if (imageRect.origin.x != 54.0 || imageRect.origin.y != 27.0 ||
        imageRect.size.width != 12.0 || imageRect.size.height != 10.0) return 1;
    NSRect titleRect = [cell titleRectForBounds:bounds];
    if (titleRect.origin.x != 70.0 || titleRect.size.width != 40.0) return 1;

    if (![cell startTrackingAt:NSMakePoint(12.0, 22.0) inView:nil]) return 1;
    cell.enabled = NO;
    if ([cell startTrackingAt:NSMakePoint(12.0, 22.0) inView:nil]) return 1;
    [cell stopTracking:NSZeroPoint at:NSZeroPoint inView:nil mouseIsUp:YES];
    return 0;
}
