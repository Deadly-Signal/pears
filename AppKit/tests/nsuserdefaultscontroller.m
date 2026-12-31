// SPDX-License-Identifier: MIT
#import <AppKit/NSController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSKeyValueCoding.h>
#import <Foundation/NSString.h>
#import <Foundation/NSUserDefaults.h>

int main(void)
{
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:
        @"org.pears.tests.defaults-controller"];
    NSUserDefaultsController *controller = [[NSUserDefaultsController alloc]
        initWithDefaults:defaults initialValues:@{ @"seed": @1 }];
    if (![[controller.values valueForKey:@"seed"] isEqual:@1])
        return 1;
    controller.appliesImmediately = NO;
    [controller.values setValue:@2 forKey:@"changed"];
    if (!controller.hasUnappliedChanges)
        return 2;
    [controller revert:nil];
    return controller.hasUnappliedChanges ? 3 : 0;
}
