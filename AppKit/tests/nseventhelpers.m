// SPDX-License-Identifier: MIT
#import <AppKit/NSEventTracker.h>
#import <AppKit/NSForceClickMonitor.h>
#import <AppKit/NSPPDParse.h>
#import <AppKit/NSMouseTracker.h>
#import <Foundation/NSData.h>
#import <Foundation/NSDictionary.h>

int main(void)
{
    NSDragEventTracker *drag = [[NSDragEventTracker alloc] init];
    drag.discardEventMask = 0x30;
    drag.location = NSMakePoint(4.0, 7.0);
    if (drag.discardEventMask != 0x30 || drag.location.x != 4.0) return 1;

    NSForceClickMonitor *force = [[NSForceClickMonitor alloc] init];
    force.progress = 0.75;
    if (force.progress != 0.75) return 2;

    NSPPDParse *parser = [[NSPPDParse alloc] init];
    const char ppd[] = "*NickName Sample Device\n";
    NSData *data = [NSData dataWithBytes:ppd length:sizeof(ppd) - 1];
    NSDictionary *result = [parser readFromFile:data];
    if (![[result objectForKey:@"NickName"] isEqual:@"Sample Device"]) return 3;

    return 0;
}
