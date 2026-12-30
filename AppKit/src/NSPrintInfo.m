// SPDX-License-Identifier: MIT
#import <AppKit/NSPrintInfo.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSValue.h>
#import <objc/runtime.h>
#include <math.h>

static NSString *const PearsLeftMarginKey = @"NSPrintLeftMargin";
static NSString *const PearsRightMarginKey = @"NSPrintRightMargin";
static NSString *const PearsTopMarginKey = @"NSPrintTopMargin";
static NSString *const PearsBottomMarginKey = @"NSPrintBottomMargin";
static NSString *const PearsHorizontalPaginationKey = @"NSPrintHorizontalPagination";
static NSString *const PearsVerticalPaginationKey = @"NSPrintVerticalPagination";
static NSString *const PearsHorizontalCenteredKey = @"NSPrintHorizontallyCentered";
static NSString *const PearsVerticalCenteredKey = @"NSPrintVerticallyCentered";
static NSString *const PearsJobDispositionKey = @"NSPrintJobDisposition";
static NSString *const PearsPaperNameKey = @"NSPaperName";
static NSString *const PearsPaperSizeKey = @"NSPaperSize";
static NSString *const PearsOrientationKey = @"NSPrintOrientation";
static NSString *const PearsScalingKey = @"NSPrintScalingFactor";
static NSString *const PearsSaveJobDisposition = @"NSPrintSaveJob";
static NSString *const PearsPreviewJobDisposition = @"NSPrintPreviewJob";
static NSString *const PearsSpoolJobDisposition = @"NSPrintSpoolJob";
static char PearsSharedPrintInfoKey;

static double PearsPrintInfoNumber(NSDictionary *attributes, NSString *key,
                                   double fallback)
{
    id value = [attributes objectForKey:key];
    if (![value respondsToSelector:@selector(doubleValue)])
        return fallback;
    double result = [value doubleValue];
    return isfinite(result) ? result : fallback;
}

static BOOL PearsPrintInfoMarginIsValid(id value)
{
    if (![value respondsToSelector:@selector(doubleValue)])
        return NO;
    double margin = [value doubleValue];
    return isfinite(margin) && margin >= 0.0;
}

@implementation NSPrintInfo

+ (instancetype)sharedPrintInfo
{
    NSPrintInfo *info = objc_getAssociatedObject(self, &PearsSharedPrintInfoKey);
    if (info == nil) {
        @synchronized(self) {
            info = objc_getAssociatedObject(self, &PearsSharedPrintInfoKey);
            if (info == nil) {
                info = [[self alloc] init];
                objc_setAssociatedObject(self, &PearsSharedPrintInfoKey, info,
                                         OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
        }
    }
    return info;
}

+ (void)setSharedPrintInfo:(NSPrintInfo *)info
{
    objc_setAssociatedObject(self, &PearsSharedPrintInfoKey, info,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

+ (NSSize)sizeForPaperName:(NSString *)name
{
    if ([name isEqualToString:@"Letter"])
        return NSMakeSize(612.0, 792.0);
    if ([name isEqualToString:@"Legal"])
        return NSMakeSize(612.0, 1008.0);
    if ([name isEqualToString:@"A4"])
        return NSMakeSize(595.275590551, 841.88976378);
    if ([name isEqualToString:@"A3"])
        return NSMakeSize(841.88976378, 1190.5511811);
    return NSZeroSize;
}

- (instancetype)init
{
    return [self initWithDictionary:nil];
}

- (void)_validateMarginAttributes
{
    NSArray *keys = @[PearsLeftMarginKey, PearsRightMarginKey,
                      PearsTopMarginKey, PearsBottomMarginKey];
    for (NSString *key in keys) {
        id value = [_attributes objectForKey:key];
        if (value != nil && !PearsPrintInfoMarginIsValid(value))
            [_attributes removeObjectForKey:key];
    }
}

- (instancetype)initWithDictionary:(NSDictionary *)dictionary
{
    self = [super init];
    if (self != nil) {
        _attributes = dictionary != nil ? [dictionary mutableCopy] : [[NSMutableDictionary alloc] init];
        [self _validatePaginationAttributes];
        [self _validatePaperAttributes];
        [self _validateMarginAttributes];
    }
    return self;
}

- (NSDictionary *)dictionary { return [_attributes copy]; }

- (id)_objectForAttributeKey:(NSString *)key { return [_attributes objectForKey:key]; }
- (void)_setObject:(id)object forAttributeKey:(NSString *)key
{
    if (object != nil)
        [_attributes setObject:object forKey:key];
    else
        [_attributes removeObjectForKey:key];
}
- (void)_validatePaginationAttributes
{
    id horizontal = [_attributes objectForKey:PearsHorizontalPaginationKey];
    id vertical = [_attributes objectForKey:PearsVerticalPaginationKey];
    if (horizontal == nil)
        [_attributes setObject:@(NSFitPagination) forKey:PearsHorizontalPaginationKey];
    if (vertical == nil)
        [_attributes setObject:@(NSAutoPagination) forKey:PearsVerticalPaginationKey];
}
- (void)_validatePaperAttributes
{
    id name = [_attributes objectForKey:PearsPaperNameKey];
    id size = [_attributes objectForKey:PearsPaperSizeKey];
    if (![name isKindOfClass:[NSString class]])
        [_attributes removeObjectForKey:PearsPaperNameKey];
    if (![size respondsToSelector:@selector(sizeValue)]) {
        [_attributes removeObjectForKey:PearsPaperSizeKey];
    } else {
        NSSize paperSize = [size sizeValue];
        if (!(paperSize.width > 0.0) || !(paperSize.height > 0.0) ||
            !isfinite(paperSize.width) || !isfinite(paperSize.height))
            [_attributes removeObjectForKey:PearsPaperSizeKey];
    }
    id orientation = [_attributes objectForKey:PearsOrientationKey];
    if ([orientation respondsToSelector:@selector(integerValue)]) {
        NSInteger value = [orientation integerValue];
        if (value != NSPortraitOrientation && value != NSLandscapeOrientation)
            [_attributes setObject:@(NSPortraitOrientation) forKey:PearsOrientationKey];
    } else if (orientation != nil) {
        [_attributes setObject:@(NSPortraitOrientation) forKey:PearsOrientationKey];
    }
    id scaling = [_attributes objectForKey:PearsScalingKey];
    if ([scaling respondsToSelector:@selector(doubleValue)]) {
        double value = [scaling doubleValue];
        if (!(value > 0.0) || !isfinite(value))
            [_attributes setObject:@1.0 forKey:PearsScalingKey];
    } else if (scaling != nil) {
        [_attributes setObject:@1.0 forKey:PearsScalingKey];
    }
}
- (double)leftMargin { return PearsPrintInfoNumber(_attributes, PearsLeftMarginKey, 72.0); }
- (void)setLeftMargin:(double)value
{
    if (isfinite(value) && value >= 0.0)
        [_attributes setObject:@(value) forKey:PearsLeftMarginKey];
}
- (double)rightMargin { return PearsPrintInfoNumber(_attributes, PearsRightMarginKey, 72.0); }
- (void)setRightMargin:(double)value
{
    if (isfinite(value) && value >= 0.0)
        [_attributes setObject:@(value) forKey:PearsRightMarginKey];
}
- (double)topMargin { return PearsPrintInfoNumber(_attributes, PearsTopMarginKey, 72.0); }
- (void)setTopMargin:(double)value
{
    if (isfinite(value) && value >= 0.0)
        [_attributes setObject:@(value) forKey:PearsTopMarginKey];
}
- (double)bottomMargin { return PearsPrintInfoNumber(_attributes, PearsBottomMarginKey, 72.0); }
- (void)setBottomMargin:(double)value
{
    if (isfinite(value) && value >= 0.0)
        [_attributes setObject:@(value) forKey:PearsBottomMarginKey];
}
- (NSUInteger)horizontalPagination
{
    return (NSUInteger)PearsPrintInfoNumber(_attributes, PearsHorizontalPaginationKey, NSFitPagination);
}
- (void)setHorizontalPagination:(NSUInteger)value
{
    [_attributes setObject:@(value <= NSClipPagination ? value : NSFitPagination)
                    forKey:PearsHorizontalPaginationKey];
}
- (NSUInteger)verticalPagination
{
    return (NSUInteger)PearsPrintInfoNumber(_attributes, PearsVerticalPaginationKey, NSAutoPagination);
}
- (void)setVerticalPagination:(NSUInteger)value
{
    [_attributes setObject:@(value <= NSClipPagination ? value : NSAutoPagination)
                    forKey:PearsVerticalPaginationKey];
}
- (BOOL)isHorizontallyCentered
{
    return PearsPrintInfoNumber(_attributes, PearsHorizontalCenteredKey, 1.0) != 0.0;
}
- (void)setHorizontallyCentered:(BOOL)value { [_attributes setObject:@(value) forKey:PearsHorizontalCenteredKey]; }
- (BOOL)isVerticallyCentered
{
    return PearsPrintInfoNumber(_attributes, PearsVerticalCenteredKey, 1.0) != 0.0;
}
- (void)setVerticallyCentered:(BOOL)value { [_attributes setObject:@(value) forKey:PearsVerticalCenteredKey]; }
- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    return [[[self class] alloc] initWithDictionary:_attributes];
}
- (void)encodeWithCoder:(NSCoder *)coder { [coder encodeObject:_attributes forKey:@"NSPrintInfoAttributes"]; }
- (instancetype)initWithCoder:(NSCoder *)coder
{
    return [self initWithDictionary:[coder decodeObjectForKey:@"NSPrintInfoAttributes"]];
}

// TODO: Complete the printer/page-format bridge and remaining Tahoe settings.
- (NSString *)paperName
{
    id name = [_attributes objectForKey:PearsPaperNameKey];
    return [name isKindOfClass:[NSString class]] ? name : nil;
}
- (void)setPaperName:(NSString *)name
{
    NSString *copy = [name isKindOfClass:[NSString class]] ? [name copy] : nil;
    [self _setObject:copy forAttributeKey:PearsPaperNameKey];
    NSSize namedSize = [[self class] sizeForPaperName:copy];
    if (namedSize.width > 0.0 && namedSize.height > 0.0)
        [self setPaperSize:namedSize];
}
- (NSSize)paperSize
{
    id value = [_attributes objectForKey:PearsPaperSizeKey];
    if ([value respondsToSelector:@selector(sizeValue)])
        return [value sizeValue];
    NSSize namedSize = [[self class] sizeForPaperName:self.paperName];
    return namedSize.width > 0.0 ? namedSize : NSMakeSize(612.0, 792.0);
}
- (void)setPaperSize:(NSSize)size
{
    if (!(size.width > 0.0) || !(size.height > 0.0) ||
        !isfinite(size.width) || !isfinite(size.height))
        return;
    [_attributes setObject:[NSValue valueWithSize:size] forKey:PearsPaperSizeKey];
}
- (NSPrintingOrientation)orientation
{
    return (NSPrintingOrientation)PearsPrintInfoNumber(_attributes, PearsOrientationKey, NSPortraitOrientation);
}
- (void)setOrientation:(NSPrintingOrientation)value
{
    [_attributes setObject:@(value == NSLandscapeOrientation ? value : NSPortraitOrientation)
                    forKey:PearsOrientationKey];
}
- (double)scalingFactor
{
    double value = PearsPrintInfoNumber(_attributes, PearsScalingKey, 1.0);
    return value > 0.0 ? value : 1.0;
}
- (void)setScalingFactor:(double)value
{
    if (value > 0.0 && isfinite(value))
        [_attributes setObject:@(value) forKey:PearsScalingKey];
}
- (NSString *)jobDisposition
{
    id value = [_attributes objectForKey:PearsJobDispositionKey];
    return [value isKindOfClass:[NSString class]] ? value : nil;
}
- (void)setJobDisposition:(NSString *)value
{
    NSString *normalized = nil;
    if ([value isKindOfClass:[NSString class]]) {
        if ([value isEqualToString:PearsSaveJobDisposition])
            normalized = PearsSaveJobDisposition;
        else if ([value isEqualToString:PearsPreviewJobDisposition])
            normalized = PearsPreviewJobDisposition;
        else if ([value isEqualToString:PearsSpoolJobDisposition])
            normalized = PearsSpoolJobDisposition;
        else
            normalized = [value copy];
    }
    [self _setObject:normalized forAttributeKey:PearsJobDispositionKey];
}
- (NSPrinter *)printer { return [_attributes objectForKey:@"NSPrintPrinter"]; }
- (void)setPrinter:(NSPrinter *)value { [self _setObject:value forAttributeKey:@"NSPrintPrinter"]; }
- (BOOL)isSelectionOnly { return PearsPrintInfoNumber(_attributes, @"NSPrintSelectionOnly", 0.0) != 0.0; }
- (void)setSelectionOnly:(BOOL)value { [_attributes setObject:@(value) forKey:@"NSPrintSelectionOnly"]; }
- (NSString *)localizedPaperName { return self.paperName; }
- (NSMutableDictionary *)printSettings { return _attributes; }
- (NSRect)imageablePageBounds
{
    NSSize size = self.paperSize;
    NSRect page = [self rectForPage];
    double scale = self.scalingFactor;
    double left = self.leftMargin;
    double right = self.rightMargin;
    double top = self.topMargin;
    double bottom = self.bottomMargin;

    if (self.orientation == NSLandscapeOrientation) {
        size = NSMakeSize(size.height, size.width);
        left = self.bottomMargin;
        right = self.topMargin;
        top = self.leftMargin;
        bottom = self.rightMargin;
    }

    // Margins can come from untrusted dictionaries, not just validated setters.
    // Normalize them before arithmetic so NaN/Inf cannot escape in the rect.
    if (!isfinite(left) || left < 0.0) left = 0.0;
    if (!isfinite(right) || right < 0.0) right = 0.0;
    if (!isfinite(top) || top < 0.0) top = 0.0;
    if (!isfinite(bottom) || bottom < 0.0) bottom = 0.0;
    double width = size.width - left - right;
    double height = size.height - top - bottom;
    if (!isfinite(width) || width < 0.0)
        width = 0.0;
    if (!isfinite(height) || height < 0.0)
        height = 0.0;
    if (!isfinite(scale) || scale <= 0.0)
        scale = 1.0;
    return NSMakeRect(page.origin.x + left * scale,
                      page.origin.y + bottom * scale,
                      width * scale, height * scale);
}

- (NSRect)rectForPage
{
    NSSize size = self.paperSize;
    if (self.orientation == NSLandscapeOrientation)
        size = NSMakeSize(size.height, size.width);
    if (!isfinite(size.width) || size.width < 0.0)
        size.width = 0.0;
    if (!isfinite(size.height) || size.height < 0.0)
        size.height = 0.0;
    return NSMakeRect(0.0, 0.0, size.width, size.height);
}
@end
