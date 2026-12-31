// SPDX-License-Identifier: MIT
#import <AppKit/NSController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSObjectController *controller = [[NSObjectController alloc] initWithContent:@"one"];
    if (![controller.contentObject isEqual:@"one"] || !controller.canRemove)
        return 1;
    controller.content = nil;
    if (controller.contentObject != nil || controller.canRemove)
        return 2;
    return 0;
}
