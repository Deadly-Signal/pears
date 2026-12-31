// SPDX-License-Identifier: MIT
#import <AppKit/NSPrinter.h>
#import <assert.h>

int main(void)
{
    NSPrinter *printer = [NSPrinter printerWithName:@"Unavailable"];
    assert([printer.name isEqualToString:@"Unavailable"]);
    assert([NSPrinter printerNames].count == 0);
    assert(printer.paperList.count == 0);
    assert([printer pageSizeForPaperName:@"Letter"].width == 0.0);
    assert(printer.deviceDescription != nil);
    return 0;
}
