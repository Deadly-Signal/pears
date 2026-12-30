// SPDX-License-Identifier: MIT
#import <AppKit/NSCell.h>
#import <AppKit/NSControl.h>

int main(void)
{
    NSCell *cell = [[NSCell alloc] initTextCell:@"Value"];
    NSControl *control = [[NSControl alloc] initWithFrame:NSZeroRect];

    if (cell.state != 0 || cell.isHighlighted || cell.controlView != nil) {
        return 1;
    }

    cell.state = 1;
    cell.highlighted = YES;
    cell.controlView = control;
    if (cell.state != 1 || !cell.isHighlighted || cell.controlView != control) {
        return 1;
    }

    cell.state = -1;
    if (cell.state != -1) return 1;

    cell.state = 0;
    cell.highlighted = NO;
    cell.controlView = nil;
    return cell.state == 0 && !cell.isHighlighted && cell.controlView == nil
        ? 0 : 1;
}
