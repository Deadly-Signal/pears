// SPDX-License-Identifier: MIT
#import <AppKit/NSAccessibilityCustom.h>
@implementation NSAccessibilityCustomChooserItemResult
@synthesize targetElement = _targetElement, targetRange = _targetRange;
@synthesize descriptionOverride = _descriptionOverride;
- (instancetype)initWithTargetElement:(id)element targetRange:(NSValue *)range
{
    if ((self = [super init])) { _targetElement = element; _targetRange = range; }
    return self;
}
@end
