// SPDX-License-Identifier: MIT
#import <AppKit/NSTextField.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char PearsTextFieldPropertiesKey;

static NSMutableDictionary *PearsTextFieldProperties(NSTextField *field, BOOL create)
{
    NSMutableDictionary *properties = objc_getAssociatedObject(field, &PearsTextFieldPropertiesKey);
    if (properties == nil && create) {
        properties = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(field, &PearsTextFieldPropertiesKey, properties,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return properties;
}

@implementation NSTextField

+ (instancetype)textFieldWithString:(NSString *)string
{
    NSTextField *field = [[self alloc] initWithFrame:NSMakeRect(0, 0, 0, 0)];
    field.stringValue = string;
    return field;
}

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        _maximumNumberOfLines = 1;
        _shouldUpdateCachedLanguageAwareOutsets = 1;
        _shouldCheckCurrentContentsForBoundsOutsets = 1;
    }
    return self;
}

#define FIELD_BOOL_PROPERTY(Name, key, defaultValue) \
- (BOOL)is##Name { return PearsTextFieldProperties(self, NO)[@key] ? \
    [PearsTextFieldProperties(self, NO)[@key] boolValue] : (defaultValue); } \
- (void)set##Name:(BOOL)value { PearsTextFieldProperties(self, YES)[@key] = @(value); }

FIELD_BOOL_PROPERTY(Editable, "editable", NO)
FIELD_BOOL_PROPERTY(Selectable, "selectable", YES)
FIELD_BOOL_PROPERTY(Bezeled, "bezeled", YES)
FIELD_BOOL_PROPERTY(Bordered, "bordered", YES)

- (BOOL)drawsBackground
{
    id value = PearsTextFieldProperties(self, NO)[@"drawsBackground"];
    return value == nil ? YES : [value boolValue];
}

- (void)setDrawsBackground:(BOOL)value
{
    PearsTextFieldProperties(self, YES)[@"drawsBackground"] = @(value);
}

- (NSString *)placeholderString { return PearsTextFieldProperties(self, NO)[@"placeholderString"]; }
- (void)setPlaceholderString:(NSString *)value
{
    NSMutableDictionary *properties = PearsTextFieldProperties(self, YES);
    if (value == nil) [properties removeObjectForKey:@"placeholderString"];
    else properties[@"placeholderString"] = [value copy];
}
- (NSColor *)backgroundColor { return PearsTextFieldProperties(self, NO)[@"backgroundColor"]; }
- (void)setBackgroundColor:(NSColor *)value
{
    NSMutableDictionary *properties = PearsTextFieldProperties(self, YES);
    if (value == nil) [properties removeObjectForKey:@"backgroundColor"];
    else properties[@"backgroundColor"] = [value copy];
}
- (NSColor *)textColor { return PearsTextFieldProperties(self, NO)[@"textColor"]; }
- (void)setTextColor:(NSColor *)value
{
    NSMutableDictionary *properties = PearsTextFieldProperties(self, YES);
    if (value == nil) [properties removeObjectForKey:@"textColor"];
    else properties[@"textColor"] = [value copy];
}
- (long long)textAlignment { return [PearsTextFieldProperties(self, NO)[@"textAlignment"] longLongValue]; }
- (void)setTextAlignment:(long long)value { PearsTextFieldProperties(self, YES)[@"textAlignment"] = @(value); }
- (unsigned long long)lineBreakStrategy { return [PearsTextFieldProperties(self, NO)[@"lineBreakStrategy"] unsignedLongLongValue]; }
- (void)setLineBreakStrategy:(unsigned long long)value { PearsTextFieldProperties(self, YES)[@"lineBreakStrategy"] = @(value); }

@end
