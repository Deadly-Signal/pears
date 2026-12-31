// SPDX-License-Identifier: MIT
#import <AppKit/NSAccessibilityCustom.h>
@implementation NSAccessibilityCustomChooser
@synthesize name = _name, itemSearchBlock = _itemSearchBlock;
- (instancetype)initWithName:(NSString *)name itemSearchBlock:(id)block
{
    if ((self = [super init])) { _name = [name copy]; _itemSearchBlock = [block copy]; }
    return self;
}
@end
