// SPDX-License-Identifier: MIT
#import <AppKit/NSController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSIndexSet.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSArrayController *controller = [[NSArrayController alloc] initWithContent:
        @[ @"a", @"b", @"c" ]];
    if (controller.arrangedObjects.count != 3 ||
        ![controller setSelectionIndex:1] ||
        ![controller.selectedObjects.firstObject isEqual:@"b"])
        return 1;
    [controller removeObjectAtArrangedObjectIndex:1];
    if (controller.arrangedObjects.count != 2)
        return 2;
    [controller addObject:@"d"];
    return controller.arrangedObjects.count == 3 ? 0 : 3;
}
