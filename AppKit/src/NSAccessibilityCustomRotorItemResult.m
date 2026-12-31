// SPDX-License-Identifier: MIT
#import <AppKit/NSAccessibilityCustom.h>
@implementation NSAccessibilityCustomRotorItemResult
@synthesize targetElement = _targetElement, targetRange = _targetRange;
@synthesize customLabel = _customLabel, itemLoadingToken = _itemLoadingToken;
- (instancetype)initWithTargetElement:(id)element
{
    if ((self = [super init])) _targetElement = element;
    return self;
}
- (instancetype)initWithItemLoadingToken:(id)token customLabel:(NSString *)label
{
    if ((self = [super init])) { _itemLoadingToken = token; _customLabel = [label copy]; }
    return self;
}
@end
