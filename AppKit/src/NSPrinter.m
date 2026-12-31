// SPDX-License-Identifier: MIT
#import <AppKit/NSPrinter.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSNumber.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <dlfcn.h>

@implementation NSPrinter
+ (BOOL)supportsSecureCoding { return YES; }
+ (NSArray *)printerNames {
    // PMPrinter APIs are optional on pearOS; avoid linking to an unavailable
    // print framework and return the backend's names only when it is present.
    typedef void *PMPrinter;
    typedef int (*GetPrinterList)(void *, void **);
    typedef int (*GetName)(PMPrinter, void **);
    GetPrinterList getPrinterList = (GetPrinterList)dlsym(RTLD_DEFAULT, "PMServerCreatePrinterList");
    GetName getName = (GetName)dlsym(RTLD_DEFAULT, "PMPrinterGetName");
    if (getPrinterList == NULL || getName == NULL) return @[];
    void *nativeList = NULL;
    if (getPrinterList(NULL, &nativeList) != 0 || nativeList == NULL) return @[];
    NSArray *printers = (__bridge NSArray *)nativeList;
    NSMutableArray *names = [NSMutableArray array];
    for (id candidate in printers) {
        void *nativeName = NULL;
        if (getName((__bridge PMPrinter)candidate, &nativeName) == 0 &&
            nativeName != NULL && [(__bridge id)nativeName isKindOfClass:[NSString class]])
            [names addObject:(__bridge id)nativeName];
    }
    return names;
}
+ (instancetype)printerWithName:(NSString *)name {
    if (name == nil) return nil;
    NSPrinter *printer = [[self alloc] init];
    printer->_printerName = [name copy];
    return printer;
}
- (instancetype)init { return [self initWithName:nil]; }
- (instancetype)initWithName:(NSString *)name {
    self = [super init];
    if (self) _printerName = [name copy];
    return self;
}
- (NSString *)name { return [_printerName copy]; }
- (NSString *)type { return @"Generic"; }
- (NSInteger)languageLevel { return 0; }
- (NSDictionary *)deviceDescription { return _cachedDeviceDescription ?: @{}; }
- (NSArray *)paperList {
    typedef void *PMPrinter;
    typedef int (*GetPaperList)(PMPrinter, void **);
    typedef int (*GetPaperName)(void *, void **);
    GetPaperList getPaperList = (GetPaperList)dlsym(RTLD_DEFAULT, "PMPrinterGetPaperList");
    GetPaperName getPaperName = (GetPaperName)dlsym(RTLD_DEFAULT, "PMPaperGetName");
    SEL selector = NSSelectorFromString(@"PMPrinter");
    if (getPaperList == NULL || getPaperName == NULL || ![self respondsToSelector:selector])
        return @[];
    PMPrinter printer = ((PMPrinter (*)(id, SEL))objc_msgSend)(self, selector);
    void *nativeList = NULL;
    if (printer == NULL || getPaperList(printer, &nativeList) != 0 || nativeList == NULL)
        return @[];
    NSMutableArray *names = [NSMutableArray array];
    for (id paper in (__bridge NSArray *)nativeList) {
        void *nativeName = NULL;
        if (getPaperName((__bridge void *)paper, &nativeName) == 0 &&
            nativeName != NULL && [(__bridge id)nativeName isKindOfClass:[NSString class]])
            [names addObject:(__bridge id)nativeName];
    }
    return names;
}
- (NSSize)pageSizeForPaperName:(NSString *)paperName {
    typedef void *PMPrinter;
    typedef int (*GetPaperList)(PMPrinter, void **);
    typedef int (*GetPaperName)(void *, void **);
    GetPaperList getPaperList = (GetPaperList)dlsym(RTLD_DEFAULT, "PMPrinterGetPaperList");
    GetPaperName getPaperName = (GetPaperName)dlsym(RTLD_DEFAULT, "PMPaperGetName");
    typedef int (*GetPaperDimension)(void *, double *);
    GetPaperDimension getPaperWidth = (GetPaperDimension)dlsym(RTLD_DEFAULT, "PMPaperGetWidth");
    GetPaperDimension getPaperHeight = (GetPaperDimension)dlsym(RTLD_DEFAULT, "PMPaperGetHeight");
    SEL selector = NSSelectorFromString(@"PMPrinter");
    if (paperName == nil || getPaperList == NULL || getPaperName == NULL ||
        getPaperWidth == NULL || getPaperHeight == NULL ||
        ![self respondsToSelector:selector]) return NSZeroSize;
    PMPrinter printer = ((PMPrinter (*)(id, SEL))objc_msgSend)(self, selector);
    void *nativeList = NULL;
    if (printer == NULL || getPaperList(printer, &nativeList) != 0 || nativeList == NULL)
        return NSZeroSize;
    for (id paper in (__bridge NSArray *)nativeList) {
        void *nativeName = NULL;
        if (getPaperName((__bridge void *)paper, &nativeName) != 0 || nativeName == NULL ||
            ![(__bridge id)nativeName isEqual:paperName]) continue;
        double width = 0.0, height = 0.0;
        if (getPaperWidth((__bridge void *)paper, &width) == 0 &&
            getPaperHeight((__bridge void *)paper, &height) == 0 &&
            width > 0.0 && height > 0.0) return NSMakeSize(width, height);
        return NSZeroSize;
    }
    return NSZeroSize;
}
- (NSInteger)status { return 0; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; return [[self class] printerWithName:_printerName]; }
- (void)encodeWithCoder:(NSCoder *)coder { [coder encodeObject:_printerName forKey:@"name"]; }
- (instancetype)initWithCoder:(NSCoder *)coder { return [self initWithName:[coder decodeObjectForKey:@"name"]]; }
@end
