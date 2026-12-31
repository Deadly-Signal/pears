// SPDX-License-Identifier: MIT
#import <AppKit/NSButtonCell.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

int main(void)
{
    NSButtonCell *cell = [[NSButtonCell alloc] initTextCell:@"Run"];
    if (class_getInstanceSize([NSButtonCell class]) != 0x130 ||
        cell == nil || ![cell.title isEqualToString:@"Run"] ||
        cell.buttonType != NSButtonTypeMomentaryPushIn)
        return 1;

    cell.alternateTitle = @"Stop";
    cell.buttonType = NSButtonTypePushOnPushOff;
    [cell performClick:nil];
    if (cell.state != 1 || ![cell.alternateTitle isEqualToString:@"Stop"])
        return 2;
    [cell performClick:nil];
    if (cell.state != 0)
        return 3;

    cell.allowsMixedState = YES;
    [cell setNextState];
    [cell setNextState];
    if (cell.state != -1)
        return 4;
    cell.keyEquivalent = @"r";
    cell.keyEquivalentModifierMask = 0x1000001;
    if (![cell.keyEquivalent isEqualToString:@"r"] ||
        cell.keyEquivalentModifierMask != 1)
        return 5;

    float delay = 0.0f, interval = 0.0f;
    [cell setPeriodicDelay:0.25f interval:0.05f];
    [cell getPeriodicDelay:&delay interval:&interval];
    if (delay != 0.25f || interval != 0.05f)
        return 6;
    return 0;
}
