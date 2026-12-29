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
    return box.boxType == 1 && box.borderType == 2 &&
           box.titlePosition == 3 && [box.title isEqualToString:@"Finder"] &&
           box.borderWidth == 1.5 && box.cornerRadius == 4.0 &&
           box.isTransparent ? 0 : 1;
}
