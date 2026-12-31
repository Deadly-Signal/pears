// SPDX-License-Identifier: MIT
#import <AppKit/NSServiceMaster.h>
#import <AppKit/NSServicesMonitor.h>
#import <AppKit/NSServicesImportFromDevicePasteboardInfo.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSServiceMaster *master = [NSServiceMaster sharedServiceMaster];
    NSObject *service = [[NSObject alloc] init];
    [master registerObject:service withServicePath:@"local/test"];
    if ([master objectForServicePath:@"local/test"] != service) return 1;
    [master unregisterObjectWithServicePath:@"local/test"];
    if ([master objectForServicePath:@"local/test"] != nil) return 2;
    NSServicesMonitor *monitor = [NSServicesMonitor monitorWithObserver:nil];
    if ([monitor.services count] != 0 || [monitor.orderedServices count] != 0) return 3;
    [monitor cancel];
    NSServicesImportFromDevicePasteboardInfo *info =
        [[NSServicesImportFromDevicePasteboardInfo alloc]
            initWithPasteboardPropertyList:@{@"localizedItemName": @"Device item"}
            ofType:@"com.apple.pasteboard.import-from-device"];
    int result = [info.localizedItemName isEqual:@"Device item"] ? 0 : 4;
    return result;
}
