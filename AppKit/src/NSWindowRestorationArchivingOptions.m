// SPDX-License-Identifier: MIT
#import <AppKit/NSWindowRestorationArchivingOptions.h>

@implementation NSWindowRestorationArchivingOptions
- (id)copyWithZone:(NSZone *)zone
{
    return [[[self class] allocWithZone:zone] init];
}
@end
