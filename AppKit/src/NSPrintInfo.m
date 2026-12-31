// SPDX-License-Identifier: MIT
#import <AppKit/NSPrintInfo.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSUserDefaults.h>
#import <Foundation/NSData.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSNull.h>
#import <CoreFoundation/CoreFoundation.h>
#import <objc/runtime.h>
#import <objc/message.h>
#include <math.h>
#include <dlfcn.h>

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
static NSString *const PearsDefaultPrinterKey = @"PearsDefaultNSPrintPrinter";
static char PearsSharedPrintInfoKey;
static char PearsPrintInfoBridgeKey;

typedef void *PearsPMPageFormat;
typedef struct { double top, left, bottom, right; } PearsPMRect;
typedef int PearsPMOrientation;

static void *PearsPMFunction(const char *name)
{
    return dlsym(RTLD_DEFAULT, name);
}

static void PearsImportNativePageFormat(NSPrintInfo *info)
{
    typedef int (*GetRect)(PearsPMPageFormat, PearsPMRect *);
    typedef int (*GetOrientation)(PearsPMPageFormat, PearsPMOrientation *);
    typedef void *PearsPMPaper;
    typedef int (*GetPaper)(PearsPMPageFormat, PearsPMPaper *);
    typedef int (*GetPaperName)(PearsPMPaper, void **);
    GetRect getPaperRect = (GetRect)PearsPMFunction("PMGetUnadjustedPaperRect");
    GetRect getPageRect = (GetRect)PearsPMFunction("PMGetUnadjustedPageRect");
    GetOrientation getOrientation = (GetOrientation)PearsPMFunction("PMGetOrientation");
    GetPaper getPaper = (GetPaper)PearsPMFunction("PMGetPageFormatPaper");
    GetPaperName getPaperName = (GetPaperName)PearsPMFunction("PMPaperGetName");
    if (![info respondsToSelector:@selector(PMPageFormat)])
        return;
    PearsPMPageFormat format = ((PearsPMPageFormat (*)(id, SEL))objc_msgSend)(
        info, @selector(PMPageFormat));
    if (format == NULL)
        return;
    PearsPMPaper paper = NULL;
    if (getPaper != NULL && getPaperName != NULL &&
        getPaper(format, &paper) == 0 && paper != NULL) {
        void *nativeName = NULL;
        if (getPaperName(paper, &nativeName) == 0 && nativeName != NULL) {
            NSString *paperName = (__bridge NSString *)nativeName;
            if ([paperName isKindOfClass:[NSString class]])
                [info setPaperName:paperName];
        }
    }
    PearsPMRect paperRect;
    if (getPaperRect != NULL && getPaperRect(format, &paperRect) == 0) {
        double width = paperRect.right - paperRect.left;
        double height = paperRect.bottom - paperRect.top;
        if (isfinite(width) && isfinite(height) && width > 0.0 && height > 0.0)
            [info setPaperSize:NSMakeSize(width, height)];
    }
    PearsPMOrientation orientation;
    if (getOrientation != NULL && getOrientation(format, &orientation) == 0)
        [info setOrientation:orientation == 2 || orientation == 4
            ? NSLandscapeOrientation : NSPortraitOrientation];
    PearsPMRect pageRect;
    if (getPaperRect != NULL && getPageRect != NULL &&
        getPaperRect(format, &paperRect) == 0 && getPageRect(format, &pageRect) == 0) {
        double left = pageRect.left - paperRect.left;
        double right = paperRect.right - pageRect.right;
        double top = pageRect.top - paperRect.top;
        double bottom = paperRect.bottom - pageRect.bottom;
        if (isfinite(left) && left >= 0.0) [info setLeftMargin:left];
        if (isfinite(right) && right >= 0.0) [info setRightMargin:right];
        if (isfinite(top) && top >= 0.0) [info setTopMargin:top];
        if (isfinite(bottom) && bottom >= 0.0) [info setBottomMargin:bottom];
    }
}

static void PearsExportNativePageFormat(NSPrintInfo *info)
{
    typedef int (*SetOrientation)(PearsPMPageFormat, PearsPMOrientation);
    typedef void *PearsPMPrinter;
    typedef int (*GetPaperList)(PearsPMPrinter, void **);
    typedef int (*GetPaperName)(void *, void **);
    typedef int (*SetPaper)(PearsPMPageFormat, void *);
    typedef int (*SetPrinter)(PearsPMPageFormat, PearsPMPrinter);
    if (![info respondsToSelector:@selector(PMPageFormat)])
        return;
    PearsPMPageFormat format = ((PearsPMPageFormat (*)(id, SEL))objc_msgSend)(
        info, @selector(PMPageFormat));
    if (format == NULL)
        return;
    SetOrientation setOrientation = (SetOrientation)PearsPMFunction("PMSetOrientation");
    if (setOrientation != NULL)
        (void)setOrientation(format, info.orientation == NSLandscapeOrientation ? 2 : 1);
    id printer = [info respondsToSelector:@selector(printer)] ? info.printer : nil;
    SEL nativePrinterSelector = NSSelectorFromString(@"PMPrinter");
    if (printer == nil || ![printer respondsToSelector:nativePrinterSelector])
        return;
    PearsPMPrinter nativePrinter =
        ((PearsPMPrinter (*)(id, SEL))objc_msgSend)(printer, nativePrinterSelector);
    GetPaperList getPaperList = (GetPaperList)PearsPMFunction("PMPrinterGetPaperList");
    GetPaperName getPaperName = (GetPaperName)PearsPMFunction("PMPaperGetName");
    SetPaper setPaper = (SetPaper)PearsPMFunction("PMSetPageFormatPaper");
    SetPrinter setPrinter =
        (SetPrinter)PearsPMFunction("PMSetPageFormatPrinter");
    if (nativePrinter != NULL && setPrinter != NULL)
        (void)setPrinter(format, nativePrinter);
    if (nativePrinter == NULL || getPaperList == NULL || getPaperName == NULL ||
        setPaper == NULL)
        return;
    CFArrayRef paperList = NULL;
    if (getPaperList(nativePrinter, (void **)&paperList) != 0 ||
        paperList == NULL)
        return;
    NSString *wantedName = info.paperName;
    CFIndex count = CFArrayGetCount(paperList);
    for (CFIndex index = 0; index < count; ++index) {
        void *paper = (void *)CFArrayGetValueAtIndex(paperList, index);
        void *nativeName = NULL;
        if (paper == NULL || getPaperName(paper, &nativeName) != 0 ||
            nativeName == NULL)
            continue;
        NSString *name = (__bridge NSString *)nativeName;
        if ([name isEqualToString:wantedName]) {
            (void)setPaper(format, paper);
            return;
        }
    }
}

static void PearsImportNativePrintSettings(NSPrintInfo *info)
{
    typedef int (*GetScaling)(PearsPMPageFormat, double *);
    GetScaling getScaling = (GetScaling)PearsPMFunction("PMGetScale");
    if (getScaling == NULL || ![info respondsToSelector:@selector(PMPageFormat)])
        return;
    PearsPMPageFormat format = ((PearsPMPageFormat (*)(id, SEL))objc_msgSend)(
        info, @selector(PMPageFormat));
    double scaling = 0.0;
    if (format != NULL && getScaling(format, &scaling) == 0 &&
        isfinite(scaling) && scaling > 0.0)
        [info setScalingFactor:scaling];
}

static void PearsExportNativePrintSettings(NSPrintInfo *info)
{
    typedef int (*SetScaling)(PearsPMPageFormat, double);
    SetScaling setScaling = (SetScaling)PearsPMFunction("PMSetScale");
    if (setScaling == NULL || ![info respondsToSelector:@selector(PMPageFormat)])
        return;
    PearsPMPageFormat format = ((PearsPMPageFormat (*)(id, SEL))objc_msgSend)(
        info, @selector(PMPageFormat));
    if (format != NULL)
        (void)setScaling(format, info.scalingFactor);
}

// PM objects are unavailable in the pearOS print stack. This companion keeps
// the bridge lifecycle and flattened snapshots without changing Tahoe ivars.
@interface PearsPrintInfoBridge : NSObject
@property (nonatomic, copy) NSDictionary *pageFormatSnapshot;
@property (nonatomic, copy) NSDictionary *printSettingsSnapshot;
@property (nonatomic) BOOL pageFormatDirty;
@property (nonatomic) BOOL printSettingsDirty;
@end
@implementation PearsPrintInfoBridge
@end

static PearsPrintInfoBridge *PearsBridge(NSPrintInfo *info, BOOL create)
{
    PearsPrintInfoBridge *bridge =
        objc_getAssociatedObject(info, &PearsPrintInfoBridgeKey);
    if (bridge == nil && create) {
        bridge = [[PearsPrintInfoBridge alloc] init];
        objc_setAssociatedObject(info, &PearsPrintInfoBridgeKey, bridge,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return bridge;
}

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

static BOOL PearsPrintInfoAttributeValueIsPropertyListSafe(id value)
{
    if ([value isKindOfClass:[NSString class]] ||
        [value isKindOfClass:[NSNumber class]] ||
        [value isKindOfClass:[NSValue class]] ||
        [value isKindOfClass:[NSData class]] ||
        [value isKindOfClass:[NSDate class]] ||
        [value isKindOfClass:[NSURL class]])
        return YES;
    if ([value isKindOfClass:[NSArray class]]) {
        for (id element in value)
            if (!PearsPrintInfoAttributeValueIsPropertyListSafe(element))
                return NO;
        return YES;
    }
    if ([value isKindOfClass:[NSDictionary class]]) {
        for (id key in value) {
            if (![key isKindOfClass:[NSString class]] ||
                !PearsPrintInfoAttributeValueIsPropertyListSafe([value objectForKey:key]))
                return NO;
        }
        return YES;
    }
    // Printer objects are the one intentional non-property-list entry used by
    // AppKit's flattened print settings; arbitrary named objects are not safe.
    Class printerClass = NSClassFromString(@"NSPrinter");
    return printerClass != Nil && [value isKindOfClass:printerClass];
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
    if (![name isKindOfClass:[NSString class]])
        return NSZeroSize;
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

+ (NSPrinter *)defaultPrinter
{
    id printer = [[NSUserDefaults standardUserDefaults] objectForKey:PearsDefaultPrinterKey];
    if ([(id)printer respondsToSelector:@selector(name)])
        return printer;
    Class printerClass = NSClassFromString(@"NSPrinter");
    SEL selector = NSSelectorFromString(@"defaultPrinter");
    if ([printerClass respondsToSelector:selector]) {
        id nativePrinter = ((id (*)(id, SEL))objc_msgSend)(printerClass, selector);
        if ([nativePrinter respondsToSelector:@selector(name)])
            return nativePrinter;
    }
    return nil;
}

+ (void)setDefaultPrinter:(NSPrinter *)printer
{
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    if ([(id)printer respondsToSelector:@selector(name)])
        [defaults setObject:printer forKey:PearsDefaultPrinterKey];
    else
        [defaults removeObjectForKey:PearsDefaultPrinterKey];
}

+ (NSArray *)allowedAttributeClasses
{
    NSMutableArray *classes = [NSMutableArray arrayWithObjects:
        [NSDictionary class], [NSMutableDictionary class], [NSString class],
        [NSNumber class], [NSValue class], [NSArray class], [NSData class],
        [NSDate class], [NSURL class], [NSNull class], nil];
    Class printerClass = NSClassFromString(@"NSPrinter");
    if (printerClass != Nil)
        [classes addObject:printerClass];
    return classes;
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
        [self _validateDictionaryValues];
        [self _validatePaperAttributes];
        [self _validateMarginAttributes];
        [self _validatePaginationAttributes];
        if ([_attributes objectForKey:PearsPaperNameKey] == nil)
            [_attributes setObject:@"Letter" forKey:PearsPaperNameKey];
        if ([_attributes objectForKey:PearsPaperSizeKey] == nil) {
            NSSize defaultSize = [[self class] sizeForPaperName:
                                  [_attributes objectForKey:PearsPaperNameKey]];
            if (!(defaultSize.width > 0.0) || !(defaultSize.height > 0.0))
                defaultSize = NSMakeSize(612.0, 792.0);
            [_attributes setObject:[NSValue valueWithSize:defaultSize]
                            forKey:PearsPaperSizeKey];
        }
        if ([_attributes objectForKey:PearsOrientationKey] == nil)
            [_attributes setObject:@(NSPortraitOrientation) forKey:PearsOrientationKey];
        if ([_attributes objectForKey:PearsScalingKey] == nil)
            [_attributes setObject:@1.0 forKey:PearsScalingKey];
        if ([_attributes objectForKey:@"NSPrintPrinter"] == nil &&
            [[self class] defaultPrinter] != nil)
            [_attributes setObject:[[self class] defaultPrinter] forKey:@"NSPrintPrinter"];
        [self _validatePaginationAttributes];
        [self _validatePaperAttributes];
        [self _validateMarginAttributes];
        [self _validateDictionaryValues];
    }
    return self;
}

- (void)_validateDictionaryValues
{
    NSArray *keys = [[_attributes allKeys] copy];
    for (id key in keys) {
        if (![key isKindOfClass:[NSString class]]) {
            [_attributes removeObjectForKey:key];
            continue;
        }
        id value = [_attributes objectForKey:key];
        if (value == nil || value == (id)[NSNull null] ||
            !PearsPrintInfoAttributeValueIsPropertyListSafe(value))
            [_attributes removeObjectForKey:key];
    }
}

- (NSDictionary *)dictionary { return [_attributes copy]; }
- (void)setDictionary:(NSDictionary *)dictionary
{
    if (![dictionary isKindOfClass:[NSDictionary class]])
        return;
    [_attributes setDictionary:dictionary];
    // Validate first so malformed values cannot influence defaults or survive
    // as apparently valid settings after normalization.
    [self _validateDictionaryValues];
    [self _validatePaperAttributes];
    [self _validateMarginAttributes];
    [self _validatePaginationAttributes];
    if ([_attributes objectForKey:PearsPaperNameKey] == nil)
        [_attributes setObject:@"Letter" forKey:PearsPaperNameKey];
    if ([_attributes objectForKey:PearsPaperSizeKey] == nil) {
        NSSize size = [[self class] sizeForPaperName:
                       [_attributes objectForKey:PearsPaperNameKey]];
        if (!(size.width > 0.0) || !(size.height > 0.0))
            size = NSMakeSize(612.0, 792.0);
        [_attributes setObject:[NSValue valueWithSize:size]
                        forKey:PearsPaperSizeKey];
    }
    if ([_attributes objectForKey:PearsOrientationKey] == nil)
        [_attributes setObject:@(NSPortraitOrientation)
                        forKey:PearsOrientationKey];
    if ([_attributes objectForKey:PearsScalingKey] == nil)
        [_attributes setObject:@1.0 forKey:PearsScalingKey];
    if ([_attributes objectForKey:@"NSPrintPrinter"] == nil &&
        [[self class] defaultPrinter] != nil)
        [_attributes setObject:[[self class] defaultPrinter]
                        forKey:@"NSPrintPrinter"];
    [self _validatePaperAttributes];
    [self _validateMarginAttributes];
    [self _validatePaginationAttributes];
    [self _validateDictionaryValues];
    PearsPrintInfoBridge *bridge = PearsBridge(self, YES);
    bridge.pageFormatDirty = YES;
    bridge.printSettingsDirty = YES;
}

- (id)_objectForAttributeKey:(NSString *)key { return [_attributes objectForKey:key]; }
- (void)_setObject:(id)object forAttributeKey:(NSString *)key
{
    if (object != nil)
        [_attributes setObject:object forKey:key];
    else
        [_attributes removeObjectForKey:key];
    PearsPrintInfoBridge *bridge = PearsBridge(self, YES);
    bridge.pageFormatDirty = YES;
    bridge.printSettingsDirty = YES;
}
- (void)_validatePaginationAttributes
{
    id horizontal = [_attributes objectForKey:PearsHorizontalPaginationKey];
    id vertical = [_attributes objectForKey:PearsVerticalPaginationKey];
    if (horizontal == nil)
        [_attributes setObject:@(NSFitPagination) forKey:PearsHorizontalPaginationKey];
    else if (![horizontal respondsToSelector:@selector(integerValue)] ||
             [horizontal integerValue] < (NSInteger)NSAutoPagination ||
             [horizontal integerValue] > (NSInteger)NSClipPagination)
        [_attributes setObject:@(NSFitPagination) forKey:PearsHorizontalPaginationKey];
    if (vertical == nil)
        [_attributes setObject:@(NSAutoPagination) forKey:PearsVerticalPaginationKey];
    else if (![vertical respondsToSelector:@selector(integerValue)] ||
             [vertical integerValue] < (NSInteger)NSAutoPagination ||
             [vertical integerValue] > (NSInteger)NSClipPagination)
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
        [self _setObject:@(value) forAttributeKey:PearsLeftMarginKey];
}
- (double)rightMargin { return PearsPrintInfoNumber(_attributes, PearsRightMarginKey, 72.0); }
- (void)setRightMargin:(double)value
{
    if (isfinite(value) && value >= 0.0)
        [self _setObject:@(value) forAttributeKey:PearsRightMarginKey];
}
- (double)topMargin { return PearsPrintInfoNumber(_attributes, PearsTopMarginKey, 72.0); }
- (void)setTopMargin:(double)value
{
    if (isfinite(value) && value >= 0.0)
        [self _setObject:@(value) forAttributeKey:PearsTopMarginKey];
}
- (double)bottomMargin { return PearsPrintInfoNumber(_attributes, PearsBottomMarginKey, 72.0); }
- (void)setBottomMargin:(double)value
{
    if (isfinite(value) && value >= 0.0)
        [self _setObject:@(value) forAttributeKey:PearsBottomMarginKey];
}
- (NSUInteger)horizontalPagination
{
    return (NSUInteger)PearsPrintInfoNumber(_attributes, PearsHorizontalPaginationKey, NSFitPagination);
}
- (void)setHorizontalPagination:(NSUInteger)value
{
    [self _setObject:@(value <= NSClipPagination ? value : NSFitPagination)
      forAttributeKey:PearsHorizontalPaginationKey];
}
- (NSUInteger)verticalPagination
{
    return (NSUInteger)PearsPrintInfoNumber(_attributes, PearsVerticalPaginationKey, NSAutoPagination);
}
- (void)setVerticalPagination:(NSUInteger)value
{
    [self _setObject:@(value <= NSClipPagination ? value : NSAutoPagination)
      forAttributeKey:PearsVerticalPaginationKey];
}
- (BOOL)isHorizontallyCentered
{
    return PearsPrintInfoNumber(_attributes, PearsHorizontalCenteredKey, 1.0) != 0.0;
}
- (void)setHorizontallyCentered:(BOOL)value { [self _setObject:@(value) forAttributeKey:PearsHorizontalCenteredKey]; }
- (BOOL)isVerticallyCentered
{
    return PearsPrintInfoNumber(_attributes, PearsVerticalCenteredKey, 1.0) != 0.0;
}
- (void)setVerticallyCentered:(BOOL)value { [self _setObject:@(value) forAttributeKey:PearsVerticalCenteredKey]; }
- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    return [[[self class] alloc] initWithDictionary:_attributes];
}
- (void)encodeWithCoder:(NSCoder *)coder { [coder encodeObject:_attributes forKey:@"NSPrintInfoAttributes"]; }
- (instancetype)initWithCoder:(NSCoder *)coder
{
    id attributes = nil;
    SEL secureDecode = @selector(decodeObjectOfClasses:forKey:);
    if ([coder respondsToSelector:secureDecode])
        attributes = ((id (*)(id, SEL, id, id))objc_msgSend)(
            coder, secureDecode, [[self class] allowedAttributeClasses],
            @"NSPrintInfoAttributes");
    else
        attributes = [coder decodeObjectForKey:@"NSPrintInfoAttributes"];
    return [self initWithDictionary:
        [attributes isKindOfClass:[NSDictionary class]] ? attributes : nil];
}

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
        [_attributes setObject:[NSValue valueWithSize:namedSize]
                        forKey:PearsPaperSizeKey];
    PearsPrintInfoBridge *bridge = PearsBridge(self, YES);
    bridge.pageFormatDirty = YES;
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
    PearsPrintInfoBridge *bridge = PearsBridge(self, YES);
    bridge.pageFormatDirty = YES;
}
- (NSPrintingOrientation)orientation
{
    return (NSPrintingOrientation)PearsPrintInfoNumber(_attributes, PearsOrientationKey, NSPortraitOrientation);
}
- (void)setOrientation:(NSPrintingOrientation)value
{
    [_attributes setObject:@(value == NSLandscapeOrientation ? value : NSPortraitOrientation)
                    forKey:PearsOrientationKey];
    PearsPrintInfoBridge *bridge = PearsBridge(self, YES);
    bridge.pageFormatDirty = YES;
}
- (double)scalingFactor
{
    double value = PearsPrintInfoNumber(_attributes, PearsScalingKey, 1.0);
    return value > 0.0 ? value : 1.0;
}
- (void)setScalingFactor:(double)value
{
    if (value > 0.0 && isfinite(value)) {
        [_attributes setObject:@(value) forKey:PearsScalingKey];
        PearsPrintInfoBridge *bridge = PearsBridge(self, YES);
        bridge.printSettingsDirty = YES;
    }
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
- (NSPrinter *)printer
{
    id value = [_attributes objectForKey:@"NSPrintPrinter"];
    return [(id)value respondsToSelector:@selector(name)] ? value : nil;
}
- (void)setPrinter:(NSPrinter *)value
{
    if (value != nil && ![(id)value respondsToSelector:@selector(name)])
        return;
    [self _setObject:value forAttributeKey:@"NSPrintPrinter"];
    // Printer identity is retained in the flattened settings dictionary. Native
    // printer ownership is optional: the PM APIs are not present on all hosts.
}
- (BOOL)isSelectionOnly { return PearsPrintInfoNumber(_attributes, @"NSPrintSelectionOnly", 0.0) != 0.0; }
- (void)setSelectionOnly:(BOOL)value { [self _setObject:@(value) forAttributeKey:@"NSPrintSelectionOnly"]; }
- (NSString *)localizedPaperName { return self.paperName; }
- (NSMutableDictionary *)printSettings
{
    PearsPrintInfoBridge *bridge = PearsBridge(self, YES);
    if (bridge.printSettingsDirty || bridge.printSettingsSnapshot == nil) {
        bridge.printSettingsSnapshot = [_attributes copy];
        bridge.printSettingsDirty = NO;
    }
    // This is a live dictionary by design. Mark it dirty before exposing it so
    // a caller's in-place edits are exported at the next PM bridge boundary.
    bridge.printSettingsDirty = YES;
    return _attributes;
}
- (void)setUpPrintOperationDefaultValues
{
    [self _validatePaginationAttributes];
    [self _validatePaperAttributes];
    [self _validateMarginAttributes];
    if (self.jobDisposition == nil)
        self.jobDisposition = PearsSpoolJobDisposition;
}
- (void)updateFromPMPageFormat
{
    PearsPrintInfoBridge *bridge = PearsBridge(self, YES);
    PearsImportNativePageFormat(self);
    if (bridge.pageFormatDirty || bridge.pageFormatSnapshot == nil) {
        NSMutableDictionary *snapshot = [NSMutableDictionary dictionary];
        for (NSString *key in @[PearsPaperNameKey, PearsPaperSizeKey,
                                PearsOrientationKey, PearsLeftMarginKey,
                                PearsRightMarginKey, PearsTopMarginKey,
                                PearsBottomMarginKey])
            if ([_attributes objectForKey:key] != nil)
                [snapshot setObject:[_attributes objectForKey:key] forKey:key];
        bridge.pageFormatSnapshot = snapshot;
        bridge.pageFormatDirty = NO;
        PearsExportNativePageFormat(self);
    } else {
        [_attributes addEntriesFromDictionary:bridge.pageFormatSnapshot];
        [self _validatePaperAttributes];
        [self _validateMarginAttributes];
        PearsImportNativePageFormat(self);
    }
}
- (void)updateFromPMPrintSettings
{
    PearsPrintInfoBridge *bridge = PearsBridge(self, YES);
    if (bridge.printSettingsDirty || bridge.printSettingsSnapshot == nil) {
        bridge.printSettingsSnapshot = [_attributes copy];
        bridge.printSettingsDirty = NO;
        PearsExportNativePrintSettings(self);
    } else {
        PearsImportNativePrintSettings(self);
        bridge.printSettingsSnapshot = [_attributes copy];
        [self _validateDictionaryValues];
    }
}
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
