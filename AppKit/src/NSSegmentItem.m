// SPDX-License-Identifier: MIT
#import <AppKit/NSSegmentItem.h>
#import <Foundation/NSString.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSValue.h>
#import <objc/runtime.h>

static char PearsSegmentItemExtraKey;

static NSMutableDictionary *PearsSegmentExtras(NSSegmentItem *item, BOOL create)
{
    NSMutableDictionary *values = objc_getAssociatedObject(item, &PearsSegmentItemExtraKey);
    if (values == nil && create) {
        values = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(item, &PearsSegmentItemExtraKey, values,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return values;
}

@implementation NSSegmentItem
- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _width = -1.0;
        _flags.needsRecalc = 1;
    }
    return self;
}
- (double)width { return width; }
- (void)setWidth:(double)value { width = value; _width = value; _flags.needsRecalc = 1; }
- (NSImage *)image { return image; }
- (void)setImage:(NSImage *)value { image = value; _image = value; _flags.needsRecalc = 1; }
- (NSImage *)alternateImage { return alternateImage; }
- (void)setAlternateImage:(NSImage *)value { alternateImage = value; _alternateImage = value; }
- (NSString *)label { return label; }
- (void)setLabel:(NSString *)value { label = [value copy]; _label = label; _flags.needsRecalc = 1; }
- (NSMenu *)menu { return menu; }
- (void)setMenu:(NSMenu *)value { menu = value; _menu = value; }
- (NSString *)toolTip { return toolTip; }
- (void)setToolTip:(NSString *)value { toolTip = [value copy]; _toolTip = toolTip; }
- (long long)toolTipTag { return toolTipTag; }
- (void)setToolTipTag:(long long)value { toolTipTag = value; _toolTipTag = value; }
- (long long)tag { return tag; }
- (void)setTag:(long long)value { tag = value; _tag = value; }

#define PEARS_SEGMENT_SCALAR(GETTER, SETTER, TYPE) \
- (TYPE)GETTER { return (TYPE)[PearsSegmentExtras(self, NO)[@#GETTER] longLongValue]; } \
- (void)SETTER:(TYPE)value { PearsSegmentExtras(self, YES)[@#GETTER] = @((long long)value); }
PEARS_SEGMENT_SCALAR(index, setIndex, long long)
PEARS_SEGMENT_SCALAR(badgeValue, setBadgeValue, long long)
PEARS_SEGMENT_SCALAR(imageScaling, setImageScaling, unsigned long long)
PEARS_SEGMENT_SCALAR(textAlignment, setTextAlignment, long long)
PEARS_SEGMENT_SCALAR(rollover, setRollover, signed char)
#undef PEARS_SEGMENT_SCALAR

- (signed char)selected { return selected; }
- (void)setSelected:(signed char)value { selected = value; }
- (signed char)disabled { return disabled; }
- (void)setDisabled:(signed char)value { disabled = value; }
- (signed char)highlighted { return highlighted; }
- (void)setHighlighted:(signed char)value { highlighted = value; }
- (signed char)showsMenuIndicator { return showsMenuIndicator; }
- (void)setShowsMenuIndicator:(signed char)value { showsMenuIndicator = value; }
- (BOOL)isEnabled { return !disabled; }
- (void)setEnabled:(BOOL)value { disabled = !value; }
- (id)target { return PearsSegmentExtras(self, NO)[@"target"]; }
- (void)setTarget:(id)value
{
    if (value == nil)
        [PearsSegmentExtras(self, YES) removeObjectForKey:@"target"];
    else
        PearsSegmentExtras(self, YES)[@"target"] = value;
}
- (SEL)action
{
    return (SEL)[PearsSegmentExtras(self, NO)[@"action"] pointerValue];
}
- (void)setAction:(SEL)value
{
    if (value == NULL)
        [PearsSegmentExtras(self, YES) removeObjectForKey:@"action"];
    else
        PearsSegmentExtras(self, YES)[@"action"] = [NSValue valueWithPointer:(const void *)value];
}
- (id)accessibilityLabel { return PearsSegmentExtras(self, NO)[@"accessibilityLabel"]; }
- (void)setAccessibilityLabel:(id)value { PearsSegmentExtras(self, YES)[@"accessibilityLabel"] = [value copy]; }
- (id)accessibilityIdentifier { return PearsSegmentExtras(self, NO)[@"accessibilityIdentifier"]; }
- (void)setAccessibilityIdentifier:(id)value { PearsSegmentExtras(self, YES)[@"accessibilityIdentifier"] = [value copy]; }
- (id)accessibilityUserInputLabels { return PearsSegmentExtras(self, NO)[@"accessibilityUserInputLabels"]; }
- (void)setAccessibilityUserInputLabels:(id)value { PearsSegmentExtras(self, YES)[@"accessibilityUserInputLabels"] = [value copy]; }
- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    NSSegmentItem *copy = [[[self class] alloc] init];
    copy.width = width;
    copy.image = image;
    copy.alternateImage = alternateImage;
    copy.label = label;
    copy.menu = menu;
    copy.toolTip = toolTip;
    copy.toolTipTag = toolTipTag;
    copy.tag = tag;
    for (NSString *key in @[@"index", @"badgeValue", @"imageScaling", @"textAlignment",
                            @"selected", @"disabled", @"highlighted", @"showsMenuIndicator",
                            @"rollover", @"accessibilityLabel", @"accessibilityIdentifier",
                            @"accessibilityUserInputLabels"]) {
        id value = PearsSegmentExtras(self, NO)[key];
        if (value != nil)
            PearsSegmentExtras(copy, YES)[key] = value;
    }
    return copy;
}
- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeDouble:width forKey:@"width"];
    [coder encodeObject:image forKey:@"image"];
    [coder encodeObject:alternateImage forKey:@"alternateImage"];
    [coder encodeObject:label forKey:@"label"];
    [coder encodeObject:menu forKey:@"menu"];
    [coder encodeObject:toolTip forKey:@"toolTip"];
    [coder encodeInt64:tag forKey:@"tag"];
    [coder encodeInt64:toolTipTag forKey:@"toolTipTag"];
    for (NSString *key in @[@"index", @"badgeValue", @"imageScaling", @"textAlignment",
                            @"selected", @"disabled", @"highlighted", @"showsMenuIndicator",
                            @"rollover", @"accessibilityLabel", @"accessibilityIdentifier",
                            @"accessibilityUserInputLabels"]) {
        id value = PearsSegmentExtras(self, NO)[key];
        if (value != nil)
            [coder encodeObject:value forKey:key];
    }
}
- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [self init];
    if (self == nil)
        return nil;
    self.width = [coder decodeDoubleForKey:@"width"];
    self.image = [coder decodeObjectForKey:@"image"];
    self.alternateImage = [coder decodeObjectForKey:@"alternateImage"];
    self.label = [coder decodeObjectForKey:@"label"];
    self.menu = [coder decodeObjectForKey:@"menu"];
    self.toolTip = [coder decodeObjectForKey:@"toolTip"];
    self.tag = [coder decodeInt64ForKey:@"tag"];
    self.toolTipTag = [coder decodeInt64ForKey:@"toolTipTag"];
    for (NSString *key in @[@"index", @"badgeValue", @"imageScaling", @"textAlignment",
                            @"selected", @"disabled", @"highlighted", @"showsMenuIndicator",
                            @"rollover", @"accessibilityLabel", @"accessibilityIdentifier",
                            @"accessibilityUserInputLabels"]) {
        id value = [coder decodeObjectForKey:key];
        if (value != nil)
            PearsSegmentExtras(self, YES)[key] = value;
    }
    return self;
}
@end
