// SPDX-License-Identifier: MIT
#import <AppKit/NSScrollEdgeEffectStyle.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char PearsScrollEdgeStyleValueKey;
@implementation NSScrollEdgeEffectStyle
+ (instancetype)automaticStyle { return [self fromAccessoryBarBackgroundValue:0]; }
+ (instancetype)softStyle { return [self fromAccessoryBarBackgroundValue:1]; }
+ (instancetype)hardStyle { return [self fromAccessoryBarBackgroundValue:2]; }
+ (instancetype)fromAccessoryBarBackgroundValue:(unsigned long long)value
{
    NSScrollEdgeEffectStyle *style = [[self alloc] init];
    objc_setAssociatedObject(style, &PearsScrollEdgeStyleValueKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return style;
}
- (unsigned long long)_equivalentAccessoryBarBackgroundValue
{ return [objc_getAssociatedObject(self, &PearsScrollEdgeStyleValueKey) unsignedLongLongValue]; }
@end
