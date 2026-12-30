// SPDX-License-Identifier: MIT
#import <AppKit/NSBox.h>

int main(void)
{
    NSBox *box = [[NSBox alloc] initWithFrame:NSMakeRect(0, 0, 120, 40)];
    box.boxType = 1;
    box.borderType = 2;
    box.titlePosition = 3;
    box.title = @"Finder";
    box.borderWidth = 1.5;
    box.cornerRadius = 4.0;
    box.transparent = YES;
    NSRect border = box.borderRect;
    NSRect title = box.titleRect;
    box.title = @"A longer Finder section heading";
    NSRect longerTitle = box.titleRect;
    box.title = @"Finder";
    return box.boxType == 1 && box.borderType == 2 &&
           box.titlePosition == 3 && [box.title isEqualToString:@"Finder"] &&
           box.borderWidth == 1.5 && box.cornerRadius == 4.0 &&
           box.isTransparent && border.origin.x == 1.5 &&
           border.origin.y == 1.5 && border.size.width == 117.0 &&
           border.size.height == 37.0 && title.size.width > 0.0 &&
           title.size.height > 0.0 && longerTitle.size.width > title.size.width ? 0 : 1;
}
