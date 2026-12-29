// SPDX-License-Identifier: MIT
#import <AppKit/NSColorSpace.h>

static void NSColorSpaceAppend(NSMutableArray *spaces, NSColorSpace *space)
{
    if (space != nil)
        [spaces addObject:space];
}

static NSColorSpace *NSColorSpaceNamed(Class colorSpaceClass, CFStringRef name)
{
    CGColorSpaceRef space = CGColorSpaceCreateWithName(name);
    if (space == NULL)
        return nil;
    NSColorSpace *result = [[colorSpaceClass alloc] initWithCGColorSpace:space];
    CGColorSpaceRelease(space);
    return result;
}

@implementation NSColorSpace

+ (BOOL)supportsSecureCoding { return YES; }

- (instancetype)initWithCGColorSpace:(CGColorSpaceRef)space
{
    if (space == NULL)
        return nil;
    self = [super init];
    if (self != nil)
        atomic_store_explicit(&_cgColorSpace, CGColorSpaceRetain(space),
                              memory_order_release);
    return self;
}

- (instancetype)initWithICCProfileData:(NSData *)data
{
    (void)data;
    return nil;
}

- (void)dealloc
{
    CGColorSpaceRef space = atomic_load_explicit(&_cgColorSpace,
                                                  memory_order_acquire);
    if (space != NULL)
        CGColorSpaceRelease(space);
}

- (CGColorSpaceRef)CGColorSpace
{
    return atomic_load_explicit(&_cgColorSpace, memory_order_acquire);
}

- (long long)numberOfColorComponents
{
    CGColorSpaceRef space = [self CGColorSpace];
    return space == NULL ? 0 : CGColorSpaceGetNumberOfComponents(space);
}

- (NSColorSpaceModel)colorSpaceModel
{
    CGColorSpaceRef space = [self CGColorSpace];
    if (space == NULL)
        return NSColorSpaceModelUnknown;
    switch (CGColorSpaceGetModel(space)) {
    case kCGColorSpaceModelMonochrome: return NSColorSpaceModelGray;
    case kCGColorSpaceModelRGB: return NSColorSpaceModelRGB;
    case kCGColorSpaceModelCMYK: return NSColorSpaceModelCMYK;
    case kCGColorSpaceModelLab: return NSColorSpaceModelLAB;
    case kCGColorSpaceModelDeviceN: return NSColorSpaceModelDeviceN;
    case kCGColorSpaceModelIndexed: return NSColorSpaceModelIndexed;
    case kCGColorSpaceModelPattern: return NSColorSpaceModelPattern;
    default: return NSColorSpaceModelUnknown;
    }
}

- (NSString *)colorSpaceName
{
    CGColorSpaceRef space = [self CGColorSpace];
    CFStringRef name = space == NULL ? NULL : CGColorSpaceCopyName(space);
    return name == NULL ? nil : CFBridgingRelease(name);
}

- (NSString *)localizedName
{
    return [self colorSpaceName];
}

- (NSData *)ICCProfileData
{
    return nil;
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    NSData *data = [self ICCProfileData];
    if (data != nil)
        [coder encodeObject:data forKey:@"NSICCProfileData"];
    else
        [coder encodeObject:[self colorSpaceName] forKey:@"NSColorSpaceName"];
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
    NSData *data = [coder decodeObjectOfClass:[NSData class]
                                        forKey:@"NSICCProfileData"];
    if (data != nil)
        return [self initWithICCProfileData:data];
    NSString *name = [coder decodeObjectOfClass:[NSString class]
                                          forKey:@"NSColorSpaceName"];
    if (name == nil)
        return nil;
    CGColorSpaceRef space =
        CGColorSpaceCreateWithName((__bridge CFStringRef)name);
    if (space == NULL)
        return nil;
    self = [self initWithCGColorSpace:space];
    CGColorSpaceRelease(space);
    return self;
}

- (NSUInteger)hash { return [[self colorSpaceName] hash]; }

- (BOOL)isEqual:(id)object
{
    if (object == self)
        return YES;
    if (![object isKindOfClass:[NSColorSpace class]])
        return NO;
    NSString *left = [self colorSpaceName];
    NSString *right = [object colorSpaceName];
    return left == right || [left isEqualToString:right];
}

+ (instancetype)colorSpaceForCGColorSpace:(CGColorSpaceRef)space
{
    return space == NULL ? nil : [[self alloc] initWithCGColorSpace:space];
}

+ (instancetype)colorSpaceForColorSpaceName:(NSString *)name
{
    if (name == nil)
        return nil;
    CGColorSpaceRef space = CGColorSpaceCreateWithName((__bridge CFStringRef)name);
    if (space == NULL)
        return nil;
    id result = [[self alloc] initWithCGColorSpace:space];
    CGColorSpaceRelease(space);
    return result;
}

+ (NSArray *)availableColorSpacesWithModel:(NSColorSpaceModel)model
{
    NSMutableArray *all = [NSMutableArray array];
    NSColorSpaceAppend(all, [self sRGBColorSpace]);
    NSColorSpaceAppend(all, [self genericRGBColorSpace]);
    NSColorSpaceAppend(all, [self deviceRGBColorSpace]);
    NSColorSpaceAppend(all, [self displayP3ColorSpace]);
    NSColorSpaceAppend(all, [self extendedSRGBColorSpace]);
    NSColorSpaceAppend(all, [self linearSRGBColorSpace]);
    NSColorSpaceAppend(all, [self extendedLinearSRGBColorSpace]);
    NSColorSpaceAppend(all, [self genericGrayColorSpace]);
    NSColorSpaceAppend(all, [self deviceGrayColorSpace]);
    NSColorSpaceAppend(all, [self genericGamma22GrayColorSpace]);
    NSColorSpaceAppend(all, [self genericCMYKColorSpace]);
    NSColorSpaceAppend(all, [self deviceCMYKColorSpace]);
    NSColorSpaceAppend(all, [self adobeRGB1998ColorSpace]);
    NSColorSpaceAppend(all, [self DCIP3ColorSpace]);
    NSMutableArray *matches = [NSMutableArray array];
    for (NSColorSpace *space in all)
        if (space != nil && (model == NSColorSpaceModelUnknown ||
                             [space colorSpaceModel] == model))
            [matches addObject:space];
    return matches;
}

+ (instancetype)sRGBColorSpace { return NSColorSpaceNamed(self, kCGColorSpaceSRGB); }
+ (instancetype)genericRGBColorSpace { return NSColorSpaceNamed(self, kCGColorSpaceGenericRGB); }
+ (instancetype)deviceRGBColorSpace
{
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    if (space == NULL)
        return nil;
    id result = [[self alloc] initWithCGColorSpace:space];
    CGColorSpaceRelease(space);
    return result;
}
+ (instancetype)displayP3ColorSpace { return NSColorSpaceNamed(self, kCGColorSpaceDisplayP3); }
+ (instancetype)extendedSRGBColorSpace { return NSColorSpaceNamed(self, kCGColorSpaceExtendedSRGB); }
+ (instancetype)linearSRGBColorSpace { return NSColorSpaceNamed(self, kCGColorSpaceLinearSRGB); }
+ (instancetype)extendedLinearSRGBColorSpace { return NSColorSpaceNamed(self, kCGColorSpaceExtendedLinearSRGB); }
+ (instancetype)genericGrayColorSpace { return NSColorSpaceNamed(self, kCGColorSpaceGenericGrayGamma2_2); }
+ (instancetype)deviceGrayColorSpace
{
    CGColorSpaceRef space = CGColorSpaceCreateDeviceGray();
    if (space == NULL)
        return nil;
    id result = [[self alloc] initWithCGColorSpace:space];
    CGColorSpaceRelease(space);
    return result;
}
+ (instancetype)genericGamma22GrayColorSpace { return NSColorSpaceNamed(self, kCGColorSpaceGenericGrayGamma2_2); }
+ (instancetype)extendedGenericGamma22GrayColorSpace { return NSColorSpaceNamed(self, kCGColorSpaceExtendedGray); }
+ (instancetype)genericCMYKColorSpace { return NSColorSpaceNamed(self, kCGColorSpaceGenericCMYK); }
+ (instancetype)deviceCMYKColorSpace
{
    CGColorSpaceRef space = CGColorSpaceCreateDeviceCMYK();
    if (space == NULL)
        return nil;
    id result = [[self alloc] initWithCGColorSpace:space];
    CGColorSpaceRelease(space);
    return result;
}
+ (instancetype)adobeRGB1998ColorSpace { return [self genericRGBColorSpace]; }
+ (instancetype)DCIP3ColorSpace { return [self displayP3ColorSpace]; }

@end
