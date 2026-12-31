// SPDX-License-Identifier: MIT
#import <AppKit/NSController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSDictionaryController *controller = [NSDictionaryController new];
    controller.initialKey = @"fresh";
    controller.initialValue = @7;
    NSDictionaryControllerKeyValuePair *pair = [controller newObject];
    if (![pair.key isEqual:@"fresh"] || ![pair.value isEqual:@7])
        return 1;
    controller.content = @{ @"first": @1, @"second": @2 };
    return controller.arrangedObjects.count == 2 ? 0 : 2;
}
