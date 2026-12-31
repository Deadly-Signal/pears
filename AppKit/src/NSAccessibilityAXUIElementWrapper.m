// SPDX-License-Identifier: MIT
#import <AppKit/NSAccessibilityCustom.h>
#import <Foundation/NSArray.h>
#import <dispatch/dispatch.h>
#import <dlfcn.h>

typedef int (*PearsAXCopyAttributeNames)(void *, void **);
typedef int (*PearsAXCopyAttributeValue)(void *, void *, void **);

static PearsAXCopyAttributeNames PearsAXGetCopyAttributeNames(void)
{
    static PearsAXCopyAttributeNames function;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        function = (PearsAXCopyAttributeNames)dlsym(
            RTLD_DEFAULT, "AXUIElementCopyAttributeNames");
    });
    return function;
}

static PearsAXCopyAttributeValue PearsAXGetCopyAttributeValue(void)
{
    static PearsAXCopyAttributeValue function;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        function = (PearsAXCopyAttributeValue)dlsym(
            RTLD_DEFAULT, "AXUIElementCopyAttributeValue");
    });
    return function;
}

@implementation NSAccessibilityAXUIElementWrapper
- (instancetype)initWithAXUIElement:(void *)element
{
    if ((self = [super init])) _elementRef = element;
    return self;
}
- (void *)AXUIElement { return _elementRef; }
- (NSArray *)accessibilityAttributeNames
{
    if (_elementRef == NULL)
        return @[];
    PearsAXCopyAttributeNames copyNames = PearsAXGetCopyAttributeNames();
    if (copyNames == NULL)
        return @[];
    void *names = NULL;
    if (copyNames(_elementRef, &names) != 0 || names == NULL)
        return @[];
    return (__bridge_transfer NSArray *)names;
}
- (id)accessibilityAttributeValue:(NSString *)attribute
{
    if (_elementRef == NULL || attribute == nil)
        return nil;
    PearsAXCopyAttributeValue copyValue = PearsAXGetCopyAttributeValue();
    if (copyValue == NULL)
        return nil;
    void *value = NULL;
    if (copyValue(_elementRef, (__bridge void *)attribute, &value) != 0 ||
        value == NULL)
        return nil;
    return (__bridge_transfer id)value;
}
- (signed char)accessibilityIsIgnored { return _elementRef == NULL; }
- (id)accessibilityWindowAttributeValueHelper
{
    return [self accessibilityAttributeValue:@"AXWindow"];
}
- (id)accessibilityTopLevelUIElementAttributeValueHelper
{
    return [self accessibilityAttributeValue:@"AXTopLevelUIElement"];
}
@end
