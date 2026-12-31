// SPDX-License-Identifier: MIT
#import <AppKit/NSPrintPanel.h>
#import <AppKit/NSPrintInfo.h>
#import <assert.h>

int main(void)
{
    NSPrintPanel *panel = [NSPrintPanel printPanel];
    NSPrintInfo *info = [[NSPrintInfo alloc] init];
    panel.title = @"Print";
    panel.prompt = @"Print";
    panel.defaultButtonTitle = @"Print";
    panel.options = 12;
    assert([panel.title isEqualToString:@"Print"]);
    assert(panel.options == 12 && panel.accessoryControllers.count == 0);
    assert([panel runModalWithPrintInfo:info] == 0);
    assert(panel.printInfo == info);
    return 0;
}
