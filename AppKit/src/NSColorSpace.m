// SPDX-License-Identifier: MIT
#import <AppKit/NSColorSpace.h>
#import "color/icc_profile.h"
#import <CoreGraphics/CGColor.h>
#import <CoreGraphics/CGColorSpace.h>

/*
 * CoreGraphics exports these ColorSync-backed operations on Tahoe, but older
 * SDK header sets used by the host build do not declare the opaque transform.
 * Keep the ABI opaque here; creation is lazy and the cached object is released
 * with the color space. When the host CoreGraphics lacks the ColorSync
 * transform family (as the staged PureDarwin library does), fall back to the
 * matching API or an equal-component copy so the type remains usable.
 */
#import <dlfcn.h>

typedef struct CGColor *CGColorRef;
typedef struct CGColorTransform *PearsCGColorTransformRef;
typedef PearsCGColorTransformRef (*PearsTransformCreateFn)(CGColorSpaceRef,
                                                           void *);
typedef void (*PearsTransformReleaseFn)(PearsCGColorTransformRef);
typedef CGColorRef (*PearsTransformConvertFn)(PearsCGColorTransformRef,
                                              CGColorRef, void *);
typedef CGColorRef (*PearsColorMatchFn)(CGColorSpaceRef, int, CGColorRef,
                                        void *);

static PearsTransformCreateFn PearsTransformCreateFunction(void)
{
    return (PearsTransformCreateFn)dlsym(RTLD_DEFAULT,
                                         "CGColorTransformCreate");
}

static PearsTransformReleaseFn PearsTransformReleaseFunction(void)
{
    return (PearsTransformReleaseFn)dlsym(RTLD_DEFAULT,
                                          "CGColorTransformRelease");
}

static PearsTransformConvertFn PearsTransformConvertFunction(void)
{
    return (PearsTransformConvertFn)dlsym(RTLD_DEFAULT,
                                          "CGColorTransformConvertColor");
}

static CGColorRef PearsConvertColorFallback(CGColorSpaceRef destination,
                                            CGColorRef color)
{
    PearsColorMatchFn match =
        (PearsColorMatchFn)dlsym(RTLD_DEFAULT,
                                 "CGColorCreateCopyByMatchingToColorSpace");
    if (match != NULL)
        return match(destination, 0, color, NULL);

    CGColorSpaceRef source = CGColorGetColorSpace(color);
    const CGFloat *components = CGColorGetComponents(color);
    if (source == NULL || components == NULL)
        return NULL;
    size_t count = CGColorGetNumberOfComponents(color);
    size_t destinationCount =
        CGColorSpaceGetNumberOfComponents(destination) + 1;
    if (count != destinationCount)
        return NULL;
    return CGColorCreate(destination, components);
}

static void NSColorSpaceAppend(NSMutableArray *spaces, NSColorSpace *space)
{
    if (space != nil)
        [spaces addObject:space];
}

static void NSColorSpaceWriteBE32(uint8_t *bytes, uint32_t value)
{
    bytes[0] = (uint8_t)(value >> 24);
    bytes[1] = (uint8_t)(value >> 16);
    bytes[2] = (uint8_t)(value >> 8);
    bytes[3] = (uint8_t)value;
}

static void NSColorSpaceWriteFixed(uint8_t *bytes, double value)
{
    int32_t fixed = (int32_t)(value * 65536.0);
    NSColorSpaceWriteBE32(bytes, (uint32_t)fixed);
}

static CGColorSpaceRef NSColorSpaceCreateInvertedGray(void)
{
    // ICC v2 gray profile with a reversed single-entry gamma table.
    uint8_t profile[164] = { 0 };
    NSColorSpaceWriteBE32(profile, sizeof(profile));
    NSColorSpaceWriteBE32(profile + 8, UINT32_C(0x02100000));
    memcpy(profile + 12, "mntr", 4);
    memcpy(profile + 16, "GRAY", 4);
    memcpy(profile + 20, "XYZ ", 4);
    memcpy(profile + 36, "acsp", 4);
    NSColorSpaceWriteFixed(profile + 68, 0.9642);
    NSColorSpaceWriteFixed(profile + 72, 1.0);
    NSColorSpaceWriteFixed(profile + 76, 0.8249);
    NSColorSpaceWriteBE32(profile + 128, 1);
    memcpy(profile + 132, "kTRC", 4);
    NSColorSpaceWriteBE32(profile + 136, 144);
    NSColorSpaceWriteBE32(profile + 140, 20);
    memcpy(profile + 144, "curv", 4);
    NSColorSpaceWriteBE32(profile + 152, 1);
    profile[156] = 0xff;
    profile[157] = 0xff;
    NSData *data = [NSData dataWithBytes:profile length:sizeof(profile)];
    return CGColorSpaceCreateWithICCData((__bridge CFDataRef)data);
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
    if (self != nil) {
        atomic_init(&_cgColorTransform, NULL);
        atomic_init(&_cgColorSpace, CGColorSpaceRetain(space));
        CFStringRef name = CGColorSpaceGetName(space);
        if (name != NULL && CFStringCompare(name, kCGColorSpaceSRGB, 0) == 0)
            _flags.colorSpaceID = 1;
        else if (name != NULL &&
                 CFStringCompare(name, kCGColorSpaceGenericRGB, 0) == 0)
            _flags.colorSpaceID = 2;
        else if (name != NULL &&
                 CFStringCompare(name, kCGColorSpaceGenericGray, 0) == 0)
            _flags.colorSpaceID = 3;
        else if (name != NULL &&
                 CFStringCompare(name, kCGColorSpaceGenericCMYK, 0) == 0)
            _flags.colorSpaceID = 7;
        else if (name != NULL &&
                 CFStringCompare(name, kCGColorSpaceLinearSRGB, 0) == 0)
            _flags.colorSpaceID = 8;
        else if (name != NULL &&
                 CFStringCompare(name, kCGColorSpaceExtendedSRGB, 0) == 0)
            _flags.colorSpaceID = 9;
        else if (name != NULL &&
                 CFStringCompare(name, kCGColorSpaceExtendedGray, 0) == 0)
            _flags.colorSpaceID = 10;
        else if (name != NULL &&
                 CFStringCompare(name, kCGColorSpaceDisplayP3, 0) == 0)
            _flags.colorSpaceID = 13;
        else if (name != NULL &&
                 CFStringCompare(name, kCGColorSpaceAdobeRGB1998, 0) == 0)
            _flags.colorSpaceID = 14;
        else if (name != NULL &&
                 CFStringCompare(name, kCGColorSpaceDCIP3, 0) == 0)
            _flags.colorSpaceID = 15;
        else if (name != NULL &&
                 CFStringCompare(name, kCGColorSpaceExtendedLinearSRGB, 0) == 0)
            _flags.colorSpaceID = 16;
        else if (name != NULL &&
                 CFStringCompare(name, kCGColorSpaceExtendedLinearDisplayP3, 0) == 0)
            _flags.colorSpaceID = 17;
    }
    return self;
}

- (instancetype)initWithICCProfileData:(NSData *)data
{
    size_t profileSize = 0;
    PearsICCProfileModel model;
    if (data == nil || !pears_icc_profile_inspect(data.bytes, data.length,
                                                  &profileSize, &model))
        return nil;
    (void)model;

    // ICC data can be carried in larger containers. CoreGraphics receives only
    // the exact profile extent declared by the validated header.
    NSData *profile = [data subdataWithRange:NSMakeRange(0, profileSize)];

    CGColorSpaceRef space =
        CGColorSpaceCreateWithICCData((__bridge CFDataRef)profile);
    if (space == NULL)
        return nil;
    self = [self initWithCGColorSpace:space];
    CGColorSpaceRelease(space);
    if (self != nil)
        _profile = profile;
    return self;
}

- (void)dealloc
{
    PearsCGColorTransformRef transform =
        atomic_load_explicit(&_cgColorTransform, memory_order_acquire);
    if (transform != NULL) {
        PearsTransformReleaseFn release = PearsTransformReleaseFunction();
        if (release != NULL)
            release(transform);
    }
    CGColorSpaceRef space = atomic_load_explicit(&_cgColorSpace,
                                                  memory_order_acquire);
    if (space != NULL)
        CGColorSpaceRelease(space);
}

- (CGColorRef)_newCGColorByConvertingCGColor:(CGColorRef)color
{
    if (color == NULL)
        return NULL;

    CGColorSpaceRef destination = [self CGColorSpace];
    if (destination == NULL)
        return NULL;

    PearsTransformCreateFn create = PearsTransformCreateFunction();
    PearsTransformConvertFn convert = PearsTransformConvertFunction();
    PearsTransformReleaseFn release = PearsTransformReleaseFunction();
    if (create == NULL || convert == NULL || release == NULL)
        return PearsConvertColorFallback(destination, color);

    PearsCGColorTransformRef transform =
        atomic_load_explicit(&_cgColorTransform, memory_order_acquire);
    while (transform == NULL) {
        PearsCGColorTransformRef candidate = create(destination, NULL);
        if (candidate == NULL)
            return PearsConvertColorFallback(destination, color);

        PearsCGColorTransformRef expected = NULL;
        if (atomic_compare_exchange_strong_explicit(
                &_cgColorTransform, &expected, candidate,
                memory_order_release, memory_order_acquire)) {
            transform = candidate;
        } else {
            release(candidate);
            transform = expected;
        }
    }

    return convert(transform, color, NULL);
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
    /*
     * Tahoe first asks the color space for its ICC profile description. Some
     * built-in spaces have no profile description, in which case AppKit uses
     * a localized label selected by its private color-space ID.
     */
    CGColorSpaceRef space = [self CGColorSpace];
    if (space == NULL)
        return nil;
    CFStringRef (*copyDescription)(CGColorSpaceRef) =
        (CFStringRef (*)(CGColorSpaceRef))dlsym(
            RTLD_DEFAULT, "CGColorSpaceCopyICCProfileDescription");
    CFStringRef description =
        copyDescription != NULL ? copyDescription(space) : NULL;
    if (description != NULL)
        return CFBridgingRelease(description);
    return [self colorSpaceName];
}

- (NSString *)description
{
    NSString *name = [self localizedName] ?: [self colorSpaceName];
    return name != nil
        ? [NSString stringWithFormat:@"<%@: %p; name = %@; model = %lld; components = %lld>",
            NSStringFromClass([self class]), self, name,
            (long long)[self colorSpaceModel], [self numberOfColorComponents]]
        : [NSString stringWithFormat:@"<%@: %p; model = %lld; components = %lld>",
            NSStringFromClass([self class]), self,
            (long long)[self colorSpaceModel], [self numberOfColorComponents]];
}

- (BOOL)allowsExtendedRange
{
    CGColorSpaceRef space = [self CGColorSpace];
    if (space == NULL)
        return NO;

    typedef bool (*PearsUsesExtendedRangeFn)(CGColorSpaceRef);
    PearsUsesExtendedRangeFn usesExtendedRange =
        (PearsUsesExtendedRangeFn)dlsym(RTLD_DEFAULT,
                                       "CGColorSpaceUsesExtendedRange");
    if (usesExtendedRange != NULL)
        return usesExtendedRange(space);

    /*
     * Older PureDarwin CoreGraphics builds do not export the Tahoe query.
     * Their named extended-range spaces have stable CoreGraphics names.
     */
    CFStringRef name = CGColorSpaceGetName(space);
    if (name == NULL)
        return NO;
    return CFStringHasPrefix(name, CFSTR("kCGColorSpaceExtended")) ||
           CFStringHasPrefix(name, CFSTR("kCGColorSpaceLinearExtended"));
}

- (BOOL)isWideGamut
{
    CFStringRef name = CGColorSpaceGetName([self CGColorSpace]);
    if (name == NULL)
        return NO;
    return CFStringCompare(name, kCGColorSpaceDisplayP3, 0) == kCFCompareEqualTo ||
           CFStringCompare(name, kCGColorSpaceDCIP3, 0) == kCFCompareEqualTo ||
           CFStringCompare(name, kCGColorSpaceAdobeRGB1998, 0) ==
               kCFCompareEqualTo ||
           CFStringHasPrefix(name, CFSTR("kCGColorSpaceExtendedLinearDisplayP3"));
}

- (BOOL)_isDeviceColorSpace
{
    CGColorSpaceRef space = [self CGColorSpace];
    if (space == NULL)
        return NO;
    CFStringRef name = CGColorSpaceGetName(space);
    if (name == NULL)
        return YES;
    return CFStringHasPrefix(name, CFSTR("kCGColorSpaceDevice")) ||
           CFStringHasPrefix(name, CFSTR("Device"));
}

- (int)_colorSpaceID
{
    return (int)(_flags.colorSpaceID);
}

- (NSData *)ICCProfileData
{
    if ([_profile isKindOfClass:[NSData class]])
        return _profile;
    CGColorSpaceRef space = [self CGColorSpace];
    CFDataRef data = space == NULL ? NULL : CGColorSpaceCopyICCData(space);
    return data == NULL ? nil : CFBridgingRelease(data);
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

- (NSUInteger)hash
{
    NSString *name = [self colorSpaceName];
    if (name != nil)
        return name.hash;
    NSData *profile = [self ICCProfileData];
    if (profile != nil)
        return profile.hash;
    /*
     * Color spaces without a stable name or ICC payload are compared by their
     * CoreGraphics identity below. Keep their hash deliberately coarse:
     * identity-derived hashes would violate the contract if CoreGraphics
     * considers two separately-created spaces equivalent.
     */
    return 0;
}

- (BOOL)isEqual:(id)object
{
    if (object == self)
        return YES;
    if (![object isKindOfClass:[NSColorSpace class]])
        return NO;
    NSString *leftName = [self colorSpaceName];
    NSString *rightName = [object colorSpaceName];
    if (leftName != nil || rightName != nil)
        return leftName != nil && rightName != nil &&
               [leftName isEqualToString:rightName];
    NSData *leftProfile = [self ICCProfileData];
    NSData *rightProfile = [object ICCProfileData];
    if (leftProfile != nil || rightProfile != nil)
        return leftProfile != nil && rightProfile != nil &&
               [leftProfile isEqualToData:rightProfile];
    CGColorSpaceRef leftSpace = [self CGColorSpace];
    CGColorSpaceRef rightSpace = [object CGColorSpace];
    return leftSpace != NULL && rightSpace != NULL &&
           CFEqual(leftSpace, rightSpace);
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
    NSColorSpaceAppend(all, [self extendedGenericGamma22GrayColorSpace]);
    NSColorSpaceAppend(all, [self genericCMYKColorSpace]);
    NSColorSpaceAppend(all, [self deviceCMYKColorSpace]);
    NSColorSpaceAppend(all, [self adobeRGB1998ColorSpace]);
    NSColorSpaceAppend(all, [self DCIP3ColorSpace]);
    NSColorSpaceAppend(all, [self _invertedDeviceGrayColorSpace]);
    NSColorSpaceAppend(all, [self _invertedGenericGrayColorSpace]);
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
+ (instancetype)genericGrayColorSpace { return NSColorSpaceNamed(self, kCGColorSpaceGenericGray); }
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
+ (instancetype)adobeRGB1998ColorSpace { return NSColorSpaceNamed(self, kCGColorSpaceAdobeRGB1998); }
+ (instancetype)DCIP3ColorSpace { return NSColorSpaceNamed(self, kCGColorSpaceDCIP3); }
+ (instancetype)_invertedDeviceGrayColorSpace
{
    CGColorSpaceRef space = NSColorSpaceCreateInvertedGray();
    if (space == NULL)
        return nil;
    id result = [[self alloc] initWithCGColorSpace:space];
    CGColorSpaceRelease(space);
    return result;
}
+ (instancetype)_invertedGenericGrayColorSpace
{
    CGColorSpaceRef space = NSColorSpaceCreateInvertedGray();
    if (space == NULL)
        return nil;
    id result = [[self alloc] initWithCGColorSpace:space];
    CGColorSpaceRelease(space);
    return result;
}
+ (instancetype)specialColorSpaceWithID:(int)identifier
{
    // The private catalog uses a one-based identifier in the 8-bit flags field.
    // Legacy archives also contain zero for the default sRGB entry.
    if (identifier == 0)
        return NSColorSpaceNamed(self, kCGColorSpaceSRGB);
    if (identifier < 1 || identifier > 17)
        return nil;
    switch (identifier) {
    case 1: return NSColorSpaceNamed(self, kCGColorSpaceSRGB);
    case 2: return NSColorSpaceNamed(self, kCGColorSpaceGenericRGB);
    case 3: return NSColorSpaceNamed(self, kCGColorSpaceGenericGray);
    case 4: {
        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
        if (space == NULL) return nil;
        id result = [[self alloc] initWithCGColorSpace:space];
        CGColorSpaceRelease(space);
        if (result != nil) ((NSColorSpace *)result)->_flags.colorSpaceID = 4;
        return result;
    }
    case 5: {
        CGColorSpaceRef space = CGColorSpaceCreateDeviceGray();
        if (space == NULL) return nil;
        id result = [[self alloc] initWithCGColorSpace:space];
        CGColorSpaceRelease(space);
        if (result != nil) ((NSColorSpace *)result)->_flags.colorSpaceID = 5;
        return result;
    }
    case 6: {
        CGColorSpaceRef space = CGColorSpaceCreateDeviceCMYK();
        if (space == NULL) return nil;
        id result = [[self alloc] initWithCGColorSpace:space];
        CGColorSpaceRelease(space);
        if (result != nil) ((NSColorSpace *)result)->_flags.colorSpaceID = 6;
        return result;
    }
    case 7: return NSColorSpaceNamed(self, kCGColorSpaceGenericCMYK);
    case 8: return NSColorSpaceNamed(self, kCGColorSpaceLinearSRGB);
    case 9: return NSColorSpaceNamed(self, kCGColorSpaceExtendedSRGB);
    case 10: return NSColorSpaceNamed(self, kCGColorSpaceExtendedGray);
    case 11: {
        NSColorSpace *result = [self _invertedGenericGrayColorSpace];
        if (result != nil) result->_flags.colorSpaceID = 11;
        return result;
    }
    case 12: {
        NSColorSpace *result = [self _invertedDeviceGrayColorSpace];
        if (result != nil) result->_flags.colorSpaceID = 12;
        return result;
    }
    case 13: return NSColorSpaceNamed(self, kCGColorSpaceDisplayP3);
    case 14: return NSColorSpaceNamed(self, kCGColorSpaceAdobeRGB1998);
    case 15: return NSColorSpaceNamed(self, kCGColorSpaceDCIP3);
    case 16: return NSColorSpaceNamed(self, kCGColorSpaceExtendedLinearSRGB);
    case 17: return NSColorSpaceNamed(self, kCGColorSpaceExtendedLinearDisplayP3);
    default: return nil;
    }
}

@end
