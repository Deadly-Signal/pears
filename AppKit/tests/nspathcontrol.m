// SPDX-License-Identifier: MIT
#import <AppKit/NSPathControl.h>
#import <Foundation/NSURL.h>
#include <assert.h>

int main(void)
{
    NSPathControl *control = [[NSPathControl alloc] initWithFrame:NSMakeRect(0, 0, 240, 24)];
    NSURL *url = [NSURL URLWithString:@"file:///Users/test/Documents"];
    NSArray *items = @[];
    NSArray *types = @[@"public.folder"];

    control.URL = url;
    control.pathItems = items;
    control.allowedTypes = types;
    control.editable = YES;
    control.pathStyle = 1;

    assert(control.URL == url || [control.URL isEqual:url]);
    assert(control.pathItems.count == 0);
    assert(control.allowedTypes.count == 1);
    assert(control.isEditable);
    assert(control.pathStyle == 1);

    return 0;
}
