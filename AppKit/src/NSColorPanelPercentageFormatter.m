// SPDX-License-Identifier: MIT
#import <AppKit/NSColorPanelPercentageFormatter.h>
#import <Foundation/NSNumber.h>
@implementation NSColorPanelPercentageFormatter
- (NSString *)stringForObjectValue:(id)value
{
    if (![value isKindOfClass:[NSNumber class]]) return nil;
    return [super stringForObjectValue:value];
}
@end
