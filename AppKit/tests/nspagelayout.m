// SPDX-License-Identifier: MIT
#import <AppKit/NSPageLayout.h>
#import <Foundation/NSObject.h>
#import <assert.h>

int main(void)
{
    NSPageLayout *layout = [NSPageLayout pageLayout];
    assert(layout != nil);
    assert(layout == [NSPageLayout pageLayout]);
    assert(layout.accessoryControllers.count == 0);
    assert([layout runModal] == 0);

    NSObject *printInfo = [[NSObject alloc] init];
    assert([layout runModalUsingPrintInfo:(id)printInfo] == 0);
    assert(layout.printInfo == (id)printInfo);
    assert([layout runModalWithPrintInfo:(id)printInfo] == 0);
    assert(layout.printInfo == (id)printInfo);

    [layout setAccessoryView:printInfo];
    assert([layout accessoryView] == printInfo);
    [layout setAccessoryView:nil];
    assert([layout accessoryView] == nil);

    NSObject *controller = [[NSObject alloc] init];
    [layout addAccessoryController:controller];
    [layout addAccessoryController:controller];
    assert(layout.accessoryControllers.count == 1);
    [layout removeAccessoryController:controller];
    assert(layout.accessoryControllers.count == 0);
    [layout removeAccessoryController:controller];
    return 0;
}
