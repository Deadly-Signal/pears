// SPDX-License-Identifier: MIT
#import <AppKit/NSPrinter.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSNull.h>

@implementation NSPrinter
+ (BOOL)supportsSecureCoding { return YES; }
+ (NSArray *)printerNames {
    // TODO: Enumerate printers through a platform print backend when available.
    return @[];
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
    // TODO: Read paper capabilities from the platform print backend.
    return @[];
}
- (NSSize)pageSizeForPaperName:(NSString *)paperName { (void)paperName; return NSZeroSize; }
- (NSInteger)status { return 0; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; return [[self class] printerWithName:_printerName]; }
- (void)encodeWithCoder:(NSCoder *)coder { [coder encodeObject:_printerName forKey:@"name"]; }
- (instancetype)initWithCoder:(NSCoder *)coder { return [self initWithName:[coder decodeObjectForKey:@"name"]]; }
@end
