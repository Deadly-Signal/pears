// SPDX-License-Identifier: MIT
#import <AppKit/NSBox.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

// Association storage preserves NSView's existing instance layout.
static char PearsBoxTypeKey;
static char PearsBoxBorderTypeKey;
static char PearsBoxTitlePositionKey;
static char PearsBoxTitleKey;
static char PearsBoxBorderWidthKey;
static char PearsBoxCornerRadiusKey;
static char PearsBoxTransparentKey;

static NSInteger PearsBoxInteger(id box, const void *key)
{
    return [objc_getAssociatedObject(box, key) integerValue];
}

static void PearsBoxSetInteger(id box, const void *key, NSInteger value)
{
    objc_setAssociatedObject(box, key, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static double PearsBoxDouble(id box, const void *key)
{
    return [objc_getAssociatedObject(box, key) doubleValue];
}

static void PearsBoxSetDouble(id box, const void *key, double value)
{
    objc_setAssociatedObject(box, key, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

@implementation NSBox

- (instancetype)initWithFrame:(NSRect)frame { return [super initWithFrame:frame]; }
- (NSBoxType)boxType { return (NSBoxType)PearsBoxInteger(self, &PearsBoxTypeKey); }
- (void)setBoxType:(NSBoxType)value { PearsBoxSetInteger(self, &PearsBoxTypeKey, value); }
- (NSBorderType)borderType { return (NSBorderType)PearsBoxInteger(self, &PearsBoxBorderTypeKey); }
- (void)setBorderType:(NSBorderType)value { PearsBoxSetInteger(self, &PearsBoxBorderTypeKey, value); }
- (NSTitlePosition)titlePosition { return (NSTitlePosition)PearsBoxInteger(self, &PearsBoxTitlePositionKey); }
- (void)setTitlePosition:(NSTitlePosition)value { PearsBoxSetInteger(self, &PearsBoxTitlePositionKey, value); }
- (NSString *)title { return objc_getAssociatedObject(self, &PearsBoxTitleKey); }
- (void)setTitle:(NSString *)title
{
    objc_setAssociatedObject(self, &PearsBoxTitleKey, [title copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (double)borderWidth { return PearsBoxDouble(self, &PearsBoxBorderWidthKey); }
- (void)setBorderWidth:(double)value { PearsBoxSetDouble(self, &PearsBoxBorderWidthKey, value); }
- (double)cornerRadius { return PearsBoxDouble(self, &PearsBoxCornerRadiusKey); }
- (void)setCornerRadius:(double)value { PearsBoxSetDouble(self, &PearsBoxCornerRadiusKey, value); }
- (BOOL)isTransparent { return [objc_getAssociatedObject(self, &PearsBoxTransparentKey) boolValue]; }
- (void)setTransparent:(BOOL)value
{
    objc_setAssociatedObject(self, &PearsBoxTransparentKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

@end
