// SPDX-License-Identifier: MIT
#import <AppKit/NSController.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

static char PearsPairKey;
static char PearsPairValue;
static char PearsPairLocalizedKey;
static char PearsPairIncluded;

@implementation NSDictionaryControllerKeyValuePair
- (NSString *)key { return objc_getAssociatedObject(self, &PearsPairKey); }
- (void)setKey:(NSString *)value
{
    NSString *old = self.key;
    objc_setAssociatedObject(self, &PearsPairKey, [value copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (![self.localizedKey isEqual:old])
        self.localizedKey = value;
}
- (id)value { return objc_getAssociatedObject(self, &PearsPairValue); }
- (void)setValue:(id)value { objc_setAssociatedObject(self, &PearsPairValue, value, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSString *)localizedKey { return objc_getAssociatedObject(self, &PearsPairLocalizedKey); }
- (void)setLocalizedKey:(NSString *)value { objc_setAssociatedObject(self, &PearsPairLocalizedKey, [value copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (BOOL)isExplicitlyIncluded { return [objc_getAssociatedObject(self, &PearsPairIncluded) boolValue]; }
- (BOOL)validateValue:(id *)value error:(NSError **)error { (void)value; if (error != NULL) *error = nil; return YES; }
- (BOOL)isEqual:(id)object
{
    return object == self || ([object isKindOfClass:[NSDictionaryControllerKeyValuePair class]] &&
        ((self.key == nil && [object key] == nil) || [self.key isEqual:[object key]]));
}
- (NSString *)description { return [NSString stringWithFormat:@"<%@: %@ = %@>", NSStringFromClass([self class]), self.key, self.value]; }
@end
