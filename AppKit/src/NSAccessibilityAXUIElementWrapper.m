// SPDX-License-Identifier: MIT
#import <AppKit/NSAccessibilityCustom.h>
@implementation NSAccessibilityAXUIElementWrapper
- (instancetype)initWithAXUIElement:(void *)element
{
    if ((self = [super init])) _elementRef = element;
    return self;
}
- (void *)AXUIElement { return _elementRef; }
// TODO: Bridge these operations through the process-safe AXUIElement C API.
- (NSArray *)accessibilityAttributeNames { return @[]; }
- (id)accessibilityAttributeValue:(NSString *)attribute { (void)attribute; return nil; }
- (signed char)accessibilityIsIgnored { return _elementRef == NULL; }
- (id)accessibilityWindowAttributeValueHelper { return nil; }
- (id)accessibilityTopLevelUIElementAttributeValueHelper { return nil; }
@end
