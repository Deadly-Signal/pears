// SPDX-License-Identifier: MIT
#import <AppKit/NSSegmentItem.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSSegmentItem *item = [NSSegmentItem new];
    item.label = @"One";
    item.width = 42.0;
    item.tag = 7;
    item.selected = YES;
    item.enabled = NO;
    if (![item.label isEqual:@"One"] || item.width != 42.0 ||
        item.tag != 7 || !item.selected || item.enabled)
        return 1;
    NSSegmentItem *copy = [item copy];
    if (copy == item || ![copy.label isEqual:item.label] ||
        copy.width != item.width || copy.tag != item.tag)
        return 2;
    return 0;
}
