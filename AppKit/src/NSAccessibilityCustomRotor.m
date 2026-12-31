// SPDX-License-Identifier: MIT
#import <AppKit/NSAccessibilityCustom.h>
#import <objc/runtime.h>
@implementation NSAccessibilityCustomRotor
@synthesize type = _type, label = _label, itemSearchDelegate = _itemSearchDelegate;
@synthesize itemLoadingDelegate = _itemLoadingDelegate;
- (instancetype)init { return [self initWithRotorType:0 itemSearchDelegate:nil]; }
- (instancetype)initWithLabel:(NSString *)label itemSearchDelegate:(id)delegate
{
    if ((self = [super init])) { _label = [label copy]; _itemSearchDelegate = delegate; }
    return self;
}
- (instancetype)initWithRotorType:(long long)type itemSearchDelegate:(id)delegate
{
    if ((self = [super init])) { _type = type; _itemSearchDelegate = delegate; }
    return self;
}
@end
