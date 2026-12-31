// SPDX-License-Identifier: MIT
#import <AppKit/NSLabelView.h>

int main(void)
{
    NSLabelView *view = [[NSLabelView alloc] initWithFrame:NSZeroRect];
    NSLabelViewCell *cell = [[NSLabelViewCell alloc] init];
    view.cell = cell;
    cell.allowsMultipleSelection = 1;
    cell.focusedPart = 2;
    [cell performClick:nil];
    return cell.diskLabelValues == 4 && cell.numParts == 7 ? 0 : 1;
}
