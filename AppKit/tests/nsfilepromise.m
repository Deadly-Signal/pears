// SPDX-License-Identifier: MIT
#import <AppKit/NSFilePromiseProvider.h>
#import <AppKit/NSFilePromiseReceiver.h>
#import <Foundation/NSDictionary.h>

int main(void)
{
    NSFilePromiseProvider *provider =
        [[NSFilePromiseProvider alloc] initWithFileType:@"public.data" delegate:nil];
    if (![[provider writableTypesForPasteboard:nil] containsObject:@"public.data"])
        return 1;
    NSFilePromiseReceiver *receiver =
        [[NSFilePromiseReceiver alloc] initWithPasteboardPropertyList:
            @{@"NSFilePromiseFilename": @"sample.dat"} ofType:@"public.data"];
    return [receiver.fileTypes containsObject:@"public.data"] &&
        [receiver.fileNames containsObject:@"sample.dat"] ? 0 : 2;
}
