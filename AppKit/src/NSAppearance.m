// SPDX-License-Identifier: MIT
#import <AppKit/NSAppearance.h>
#import <Foundation/NSString.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSThread.h>
#import <objc/runtime.h>

NSAppearanceName const NSAppearanceNameAqua = @"NSAppearanceNameAqua";
NSAppearanceName const NSAppearanceNameDarkAqua = @"NSAppearanceNameDarkAqua";
NSAppearanceName const NSAppearanceNameVibrantLight = @"NSAppearanceNameVibrantLight";
NSAppearanceName const NSAppearanceNameVibrantDark = @"NSAppearanceNameVibrantDark";
NSAppearanceName const NSAppearanceNameAccessibilityHighContrastAqua = @"NSAppearanceNameAccessibilityHighContrastAqua";
NSAppearanceName const NSAppearanceNameAccessibilityHighContrastDarkAqua = @"NSAppearanceNameAccessibilityHighContrastDarkAqua";
NSAppearanceName const NSAppearanceNameAccessibilityHighContrastVibrantLight = @"NSAppearanceNameAccessibilityHighContrastVibrantLight";
NSAppearanceName const NSAppearanceNameAccessibilityHighContrastVibrantDark = @"NSAppearanceNameAccessibilityHighContrastVibrantDark";

static NSString * const pearsAppearanceThreadKey = @"PearsCurrentAppearance";
static NSString * const pearsDrawingAppearanceThreadKey = @"PearsCurrentDrawingAppearance";
static char pearsAppearanceThreadStateKey;

static NSMutableDictionary *appearance_thread_state(void)
{
    NSThread *thread = [NSThread currentThread];
    NSMutableDictionary *state = objc_getAssociatedObject(thread,
        &pearsAppearanceThreadStateKey);
    if (state == nil) {
        state = [[NSMutableDictionary alloc] init];
        objc_setAssociatedObject(thread, &pearsAppearanceThreadStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

static BOOL appearance_name_is_known(NSString *name)
{
    return [name isEqualToString:NSAppearanceNameAqua] ||
        [name isEqualToString:NSAppearanceNameDarkAqua] ||
        [name isEqualToString:NSAppearanceNameVibrantLight] ||
        [name isEqualToString:NSAppearanceNameVibrantDark] ||
        [name isEqualToString:NSAppearanceNameAccessibilityHighContrastAqua] ||
        [name isEqualToString:NSAppearanceNameAccessibilityHighContrastDarkAqua] ||
        [name isEqualToString:NSAppearanceNameAccessibilityHighContrastVibrantLight] ||
        [name isEqualToString:NSAppearanceNameAccessibilityHighContrastVibrantDark];
}

@implementation NSAppearance

// TODO: Resolve catalog-backed colors and widgets through a CoreUI-compatible
// renderer when that backend is available.

+ (instancetype)appearanceNamed:(NSAppearanceName)name
{
    if (![name isKindOfClass:[NSString class]] || !appearance_name_is_known(name))
        return nil;
    return [[self alloc] initWithAppearanceNamed:name bundle:nil];
}

- (instancetype)initWithAppearanceNamed:(NSAppearanceName)name bundle:(id)bundle
{
    if (![name isKindOfClass:[NSString class]] || name.length == 0)
        return nil;
    self = [super init];
    if (self != nil) {
        _name = [name copy];
        _bundle = bundle;
        _allowsVibrancy = [name hasPrefix:@"NSAppearanceNameVibrant"] ||
            [name hasSuffix:@"VibrantLight"] || [name hasSuffix:@"VibrantDark"];
    }
    return self;
}

- (NSString *)name { return _name; }
- (BOOL)allowsVibrancy { return _allowsVibrancy != 0; }

+ (NSAppearance *)currentAppearance
{
    return [appearance_thread_state() objectForKey:pearsAppearanceThreadKey]
        ?: [self appearanceNamed:NSAppearanceNameAqua];
}

+ (void)setCurrentAppearance:(NSAppearance *)appearance
{
    NSMutableDictionary *dictionary = appearance_thread_state();
    if ([appearance isKindOfClass:[NSAppearance class]])
        [dictionary setObject:appearance forKey:pearsAppearanceThreadKey];
    else
        [dictionary removeObjectForKey:pearsAppearanceThreadKey];
}

+ (NSAppearance *)currentDrawingAppearance
{
    return [appearance_thread_state() objectForKey:pearsDrawingAppearanceThreadKey]
        ?: [self currentAppearance];
}

- (NSAppearanceName)bestMatchFromAppearancesWithNames:(NSArray<NSAppearanceName> *)names
{
    if (![names isKindOfClass:[NSArray class]])
        return nil;
    BOOL dark = [_name containsString:@"DarkAqua"] || [_name hasSuffix:@"VibrantDark"];
    BOOL highContrast = [_name containsString:@"HighContrast"];
    NSAppearanceName preferred = highContrast ?
        (dark ? NSAppearanceNameAccessibilityHighContrastDarkAqua :
                NSAppearanceNameAccessibilityHighContrastAqua) :
        (dark ? NSAppearanceNameDarkAqua : NSAppearanceNameAqua);
    for (NSString *candidate in names) {
        if ([candidate isKindOfClass:[NSString class]] &&
            [candidate isEqualToString:preferred])
            return candidate;
    }
    for (NSString *candidate in names) {
        if ([candidate isKindOfClass:[NSString class]] &&
            [candidate isEqualToString:_name])
            return candidate;
    }
    for (id candidate in names) {
        if ([candidate isKindOfClass:[NSString class]])
            return candidate;
    }
    return nil;
}

- (void)performAsCurrentDrawingAppearance:(void (^)(void))block
{
    if (block == nil)
        return;
    NSMutableDictionary *dictionary = appearance_thread_state();
    id previous = [dictionary objectForKey:pearsDrawingAppearanceThreadKey];
    [dictionary setObject:self forKey:pearsDrawingAppearanceThreadKey];
    @try {
        block();
    } @finally {
        if (previous != nil)
            [dictionary setObject:previous forKey:pearsDrawingAppearanceThreadKey];
        else
            [dictionary removeObjectForKey:pearsDrawingAppearanceThreadKey];
    }
}
@end
