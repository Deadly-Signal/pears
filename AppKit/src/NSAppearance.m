// SPDX-License-Identifier: MIT
#import <AppKit/NSAppearance.h>
#import <Foundation/NSString.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSThread.h>
#import <Foundation/NSCoder.h>
#import <objc/runtime.h>

NSAppearanceName const NSAppearanceNameAqua = @"NSAppearanceNameAqua";
NSAppearanceName const NSAppearanceNameDarkAqua = @"NSAppearanceNameDarkAqua";
NSAppearanceName const NSAppearanceNameVibrantLight = @"NSAppearanceNameVibrantLight";
NSAppearanceName const NSAppearanceNameVibrantDark = @"NSAppearanceNameVibrantDark";
NSAppearanceName const NSAppearanceNameAccessibilityHighContrastAqua = @"NSAppearanceNameAccessibilityHighContrastAqua";
NSAppearanceName const NSAppearanceNameAccessibilityHighContrastDarkAqua = @"NSAppearanceNameAccessibilityHighContrastDarkAqua";
NSAppearanceName const NSAppearanceNameAccessibilityHighContrastVibrantLight = @"NSAppearanceNameAccessibilityHighContrastVibrantLight";
NSAppearanceName const NSAppearanceNameAccessibilityHighContrastVibrantDark = @"NSAppearanceNameAccessibilityHighContrastVibrantDark";

static NSString * const appearanceThreadKey = @"PearsCurrentAppearance";
static NSString * const drawingThreadKey = @"PearsCurrentDrawingAppearance";
static char appearanceThreadStateKey;
static char appearanceTintKey;
static const unsigned long long darkOverrideBit = 1;
static const unsigned long long contrastOverrideBit = 2;
static unsigned long long systemAppearanceOverrides;

static NSMutableDictionary *thread_state(void)
{
    NSThread *thread = [NSThread currentThread];
    NSMutableDictionary *state = objc_getAssociatedObject(thread, &appearanceThreadStateKey);
    if (state == nil) {
        state = [[NSMutableDictionary alloc] init];
        objc_setAssociatedObject(thread, &appearanceThreadStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

static NSArray *known_names(void)
{
    static NSArray *names;
    @synchronized ([NSAppearance class]) {
        if (names == nil) names = [[NSArray alloc] initWithObjects:
            NSAppearanceNameAqua, NSAppearanceNameDarkAqua,
            NSAppearanceNameVibrantLight, NSAppearanceNameVibrantDark,
            NSAppearanceNameAccessibilityHighContrastAqua,
            NSAppearanceNameAccessibilityHighContrastDarkAqua,
            NSAppearanceNameAccessibilityHighContrastVibrantLight,
            NSAppearanceNameAccessibilityHighContrastVibrantDark, nil];
    }
    return names;
}

static BOOL valid_name(id name)
{
    return [name isKindOfClass:[NSString class]] && [name length] != 0;
}

static BOOL contains_name(NSArray *names, NSString *name)
{
    for (id item in names)
        if ([item isKindOfClass:[NSString class]] && [item isEqualToString:name]) return YES;
    return NO;
}

static NSString *semantic_name(BOOL dark, BOOL contrast, BOOL vibrant)
{
    if (contrast) {
        if (vibrant) return dark ? NSAppearanceNameAccessibilityHighContrastVibrantDark :
                                   NSAppearanceNameAccessibilityHighContrastVibrantLight;
        return dark ? NSAppearanceNameAccessibilityHighContrastDarkAqua :
                      NSAppearanceNameAccessibilityHighContrastAqua;
    }
    if (vibrant) return dark ? NSAppearanceNameVibrantDark : NSAppearanceNameVibrantLight;
    return dark ? NSAppearanceNameDarkAqua : NSAppearanceNameAqua;
}

@implementation NSAppearance

+ (BOOL)supportsSecureCoding { return YES; }

+ (instancetype)appearanceNamed:(NSAppearanceName)name
{
    if (!valid_name(name) || !contains_name(known_names(), name)) return nil;
    static NSMutableDictionary *cache;
    @synchronized (self) {
        if (cache == nil) cache = [[NSMutableDictionary alloc] init];
        NSAppearance *appearance = [cache objectForKey:name];
        if (appearance == nil) {
            appearance = [[self alloc] initWithAppearanceNamed:name bundle:nil];
            if (appearance != nil) [cache setObject:appearance forKey:name];
        }
        return appearance;
    }
}

- (instancetype)initWithAppearanceNamed:(NSAppearanceName)name bundle:(id)bundle
{
    if (!valid_name(name)) return nil;
    self = [super init];
    if (self != nil) {
        _name = [name copy];
        _bundle = bundle;
        _allowsVibrancy = [name containsString:@"Vibrant"];
        _allowsSystemTintColors = 1;
        _allowsCustomTintColors = 1;
        _maxScaleFactor = 3.0;
        _glyphBrightness = [name containsString:@"Dark"] ? 1.0 : 0.0;
    }
    return self;
}

- (instancetype)initWithCoder:(id)coder
{
    NSString *name = [coder decodeObjectForKey:@"NSAppearanceName"];
    if (!valid_name(name)) name = [coder decodeObjectForKey:@"name"];
    if (!valid_name(name) || !contains_name(known_names(), name)) return nil;
    id bundle = [coder decodeObjectForKey:@"NSAppearanceBundle"];
    if (bundle == nil) bundle = [coder decodeObjectForKey:@"bundle"];
    return [self initWithAppearanceNamed:name bundle:bundle];
}

- (void)encodeWithCoder:(id)coder
{
    [coder encodeObject:_name forKey:@"NSAppearanceName"];
    if (_bundle != nil) [coder encodeObject:_bundle forKey:@"NSAppearanceBundle"];
}

- (NSString *)name { return _name; }
- (BOOL)allowsVibrancy { return _allowsVibrancy != 0; }
- (NSString *)uniqueIdentifier { return _name; }
- (id)tintColor { return objc_getAssociatedObject(self, &appearanceTintKey) ?: _tintColor; }
- (id)_bundle { return _bundle; }
- (void *)_coreUIRenderer { return _coreUIRenderer; }
- (id)_coreUICatalog { return _coreUICatalog; }
- (void)_initializeCoreUI { /* TODO: Initialize CoreUI only when a renderer provider is available. */ }

- (void)_setTintColor:(id)color
{
    objc_setAssociatedObject(self, &appearanceTintKey, color, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (BOOL)isEqual:(id)object
{
    if (object == self) return YES;
    if (![object isKindOfClass:[NSAppearance class]]) return NO;
    NSAppearance *other = object;
    return [_name isEqualToString:other->_name] && ((_bundle == other->_bundle) ||
        [_bundle isEqual:other->_bundle]);
}

- (NSUInteger)hash { return [_name hash] ^ [_bundle hash]; }
- (NSString *)description { return [NSString stringWithFormat:@"<%@: %p; name=%@>",
                                    NSStringFromClass([self class]), self, _name]; }
- (NSString *)debugDescription { return [self description]; }

+ (NSAppearance *)currentAppearance
{
    id appearance = [thread_state() objectForKey:appearanceThreadKey];
    if (appearance != nil) return appearance;
    unsigned long long flags = [self _effectiveSystemAppearanceOverrides];
    BOOL dark = (flags & darkOverrideBit) != 0;
    BOOL contrast = (flags & contrastOverrideBit) != 0;
    return [self appearanceNamed:semantic_name(dark, contrast, NO)];
}

+ (void)setCurrentAppearance:(NSAppearance *)appearance
{
    NSMutableDictionary *state = thread_state();
    if ([appearance isKindOfClass:[NSAppearance class]])
        [state setObject:appearance forKey:appearanceThreadKey];
    else
        [state removeObjectForKey:appearanceThreadKey];
}

+ (NSAppearance *)currentDrawingAppearance
{
    return [thread_state() objectForKey:drawingThreadKey] ?: [self currentAppearance];
}

+ (void)_performWithCurrentAppearance:(NSAppearance *)appearance usingBlock:(void (^)(void))block
{
    if (![appearance isKindOfClass:[NSAppearance class]] || block == nil) return;
    NSMutableDictionary *state = thread_state();
    id previous = [state objectForKey:appearanceThreadKey];
    [state setObject:appearance forKey:appearanceThreadKey];
    @try { block(); }
    @finally {
        if (previous != nil) [state setObject:previous forKey:appearanceThreadKey];
        else [state removeObjectForKey:appearanceThreadKey];
    }
}

- (void)performAsCurrentDrawingAppearance:(void (^)(void))block
{
    if (block == nil) return;
    NSMutableDictionary *state = thread_state();
    id previous = [state objectForKey:drawingThreadKey];
    [state setObject:self forKey:drawingThreadKey];
    @try { block(); }
    @finally {
        if (previous != nil) [state setObject:previous forKey:drawingThreadKey];
        else [state removeObjectForKey:drawingThreadKey];
    }
}

- (NSAppearanceName)bestMatchFromAppearancesWithNames:(NSArray<NSAppearanceName> *)names
{
    if (![names isKindOfClass:[NSArray class]] || [names count] == 0) return nil;
    BOOL dark = [_name containsString:@"Dark"];
    BOOL contrast = [_name containsString:@"HighContrast"];
    BOOL vibrant = [_name containsString:@"Vibrant"];
    NSString *preferred = semantic_name(dark, contrast, vibrant);
    if (contains_name(names, preferred)) return preferred;
    /* Prefer preserving contrast and light/dark semantics, then vibrancy. */
    NSString *fallbacks[] = {
        semantic_name(dark, contrast, NO), semantic_name(dark, NO, vibrant),
        semantic_name(dark, NO, NO), semantic_name(!dark, contrast, vibrant),
        semantic_name(!dark, contrast, NO), semantic_name(!dark, NO, vibrant),
        semantic_name(!dark, NO, NO)
    };
    for (NSUInteger i = 0; i < sizeof(fallbacks) / sizeof(fallbacks[0]); i++)
        if (contains_name(names, fallbacks[i])) return fallbacks[i];
    for (id candidate in names)
        if ([candidate isKindOfClass:[NSString class]]) return candidate;
    return nil;
}

+ (void)_setSystemAppearanceTestingOverride:(long long)override
{
    [self _setSystemAppearanceTestingOverrides:(unsigned long long)override];
}
+ (void)_setSystemAppearanceTestingOverrides:(unsigned long long)overrides
{
    @synchronized (self) { systemAppearanceOverrides = overrides; }
}
+ (unsigned long long)_effectiveSystemAppearanceOverrides
{
    @synchronized (self) { return systemAppearanceOverrides; }
}

+ (NSAppearance *)_aquaAppearance { return [self appearanceNamed:NSAppearanceNameAqua]; }
+ (NSAppearance *)_darkAquaAppearance { return [self appearanceNamed:NSAppearanceNameDarkAqua]; }
+ (NSAppearance *)_aquaAppearanceWithAccessibility:(BOOL)value
{ return [self appearanceNamed:value ? NSAppearanceNameAccessibilityHighContrastAqua : NSAppearanceNameAqua]; }
+ (NSAppearance *)_darkAquaAppearanceWithAccessibility:(BOOL)value
{ return [self appearanceNamed:value ? NSAppearanceNameAccessibilityHighContrastDarkAqua : NSAppearanceNameDarkAqua]; }
+ (NSAppearance *)_applicationAppearance { return [self currentAppearance]; }
+ (NSAppearance *)_systemAppearanceProxy { return [self currentAppearance]; }
+ (NSAppearance *)_menuBarAppearanceProxy { return [self currentAppearance]; }
+ (NSAppearance *)_vibrantDarkAppearance { return [self appearanceNamed:NSAppearanceNameVibrantDark]; }
+ (NSAppearance *)_vibrantLightAppearance { return [self appearanceNamed:NSAppearanceNameVibrantLight]; }
+ (NSAppearance *)_fauxVibrantDarkAppearance
{ NSAppearance *a = [self _vibrantDarkAppearance]; a->_isFauxVibrant = 1; return a; }
+ (NSAppearance *)_fauxVibrantLightAppearance
{ NSAppearance *a = [self _vibrantLightAppearance]; a->_isFauxVibrant = 1; return a; }
+ (NSAppearance *)_contentBackgroundAppearance { return [self _aquaAppearance]; }
+ (NSAppearance *)_controlStripAppearance { return [self _vibrantDarkAppearance]; }
+ (NSAppearance *)_syrahAppearance { return [self _aquaAppearance]; }
+ (NSAppearance *)_functionRowAppearance { return [self _darkAquaAppearance]; }
+ (id)colorByAdjustingLightnessOfColor:(id)color darker:(BOOL)darker { (void)darker; return color; }

- (BOOL)_backstoppedByFullAppearance { return !_allowsVibrancy; }
- (BOOL)_isFauxVibrant { return _isFauxVibrant != 0; }
- (BOOL)_wantsSolarium { return _wantsSolarium != 0; }
- (double)_textGlyphBrightnessMultiplier { return _glyphBrightness; }
- (unsigned long long)_textGlyphColorTemperature { return _colorTemperature; }
- (BOOL)_prefersMoreHorizontalContentIndicators { return NO; }
- (BOOL)_prefersSliderAccessoryStepBehavior { return NO; }
- (NSSize)_minimumSizeForStandardButton { return NSMakeSize(0, 0); }
- (NSSize)_minimumSizeForToolbarButton { return NSMakeSize(0, 0); }
- (NSSize)_minimumSizeForSmallToolbarButton { return NSMakeSize(0, 0); }
- (NSSize)_minimumSizeForCompressedButton { return NSMakeSize(0, 0); }
- (NSSize)_minimumSizeForStandardSegment { return NSMakeSize(0, 0); }
- (NSSize)_minimumSizeForCompressedSegment { return NSMakeSize(0, 0); }
- (double)_maxScaleFactor { return _maxScaleFactor; }
- (BOOL)_allowsScrollers { return YES; }
- (BOOL)_disallowsFontSmoothing { return NO; }
- (id)_appearanceForNonVibrantContent { return [NSAppearance appearanceNamed:
    semantic_name([_name containsString:@"Dark"], [_name containsString:@"HighContrast"], NO)]; }
- (BOOL)_allowsVibrancyForColor:(id)color { (void)color; return [self allowsVibrancy]; }
- (BOOL)_allowsVibrancyForForegroundColorsInAttributedString:(id)string
{ (void)string; return [self allowsVibrancy]; }
- (NSSize)_intrinsicContentSizeForWidget:(id)widget { (void)widget; return NSMakeSize(0, 0); }
- (NSEdgeInsets)_alignmentRectInsetsForWidget:(id)widget
{ (void)widget; return (NSEdgeInsets){0, 0, 0, 0}; }
- (BOOL)_allowsCustomControlTintColors { return _allowsCustomTintColors != 0; }
- (BOOL)_allowsSystemControlTintColors { return _allowsSystemTintColors != 0; }

@end
