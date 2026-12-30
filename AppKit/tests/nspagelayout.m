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

    NSObject *controller = [[NSObject alloc] init];
    [layout addAccessoryController:controller];
    [layout addAccessoryController:controller];
    assert(layout.accessoryControllers.count == 1);
    [layout removeAccessoryController:controller];
    assert(layout.accessoryControllers.count == 0);
    [layout removeAccessoryController:controller];
    return 0;
}
