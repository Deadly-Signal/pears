// SPDX-License-Identifier: MIT
#import <AppKit/NSCustomObject.h>
#import <AppKit/NSCustomResource.h>
#import <AppKit/NSClassSwapper.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSCustomObject *custom = [[NSCustomObject alloc] init];
    custom.className = @"NSObject";
    if (![custom.className isEqualToString:@"NSObject"] || ![custom nibInstantiate])
        return 1;

    NSCustomResource *resource = [[NSCustomResource alloc] init];
    resource.resourceName = @"example";
    resource.variableValue = 0.5;
    if (![resource.resourceName isEqualToString:@"example"] ||
        resource.variableValue != 0.5)
        return 2;

    NSClassSwapper *swapper = [[NSClassSwapper alloc] init];
    swapper.className = @"NSObject";
    if (![swapper.className isEqualToString:@"NSObject"])
        return 3;
    return 0;
}
