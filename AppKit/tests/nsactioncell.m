// SPDX-License-Identifier: MIT
#import <AppKit/NSActionCell.h>
#import <AppKit/NSControl.h>

int main(void)
{
    NSActionCell *cell = [[NSActionCell alloc] init];
    NSControl *control = [[NSControl alloc] init];
    NSObject *other = [[NSObject alloc] init];
    [cell setControlView:control];
    if ([cell controlView] != control) return 1;
    [cell setControlView:other];
    if ([cell controlView] != nil) return 2;
    [cell setControlView:nil];
    if ([cell controlView] != nil) return 3;
    return 0;
}
