// SPDX-License-Identifier: MIT
#import <AppKit/NSPathControl.h>
#import <Foundation/NSURL.h>
#include <assert.h>

int main(void)
{
    NSPathControl *control = [[NSPathControl alloc] initWithFrame:NSMakeRect(0, 0, 240, 24)];
    NSURL *url = [NSURL URLWithString:@"file:///Users/test/Documents"];
    NSArray *types = @[@"public.folder"];

    control.pathItems = @[];
    control.URL = url;
    control.allowedTypes = types;
    control.editable = YES;
    control.pathStyle = 1;

    assert([control.URL isEqual:url]);
    assert(control.pathItems.count >= 3);
    NSPathControlItem *leaf = [control.pathItems objectAtIndex:
        control.pathItems.count - 1];
    assert([leaf.title isEqualToString:@"Documents"]);
    assert([leaf.URL isEqual:url]);
    assert(control.allowedTypes.count == 1);
    assert(control.isEditable);
    assert(control.pathStyle == 1);

    NSPathControlItem *custom = [[NSPathControlItem alloc] init];
    custom.URL = [NSURL URLWithString:@"file:///tmp/custom"];
    custom.title = @"Custom";
    control.pathItems = @[custom];
    assert(control.URL == custom.URL || [control.URL isEqual:custom.URL]);
    assert(control.pathItems.count == 1);
    NSPathControlItem *selected = [control.pathItems objectAtIndex:0];
    assert([selected.title isEqualToString:@"Custom"]);

    return 0;
}
