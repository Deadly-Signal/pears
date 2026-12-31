// SPDX-License-Identifier: MIT
#import <AppKit/NSUserInterfaceTheme.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

static char PearsThemeNameKey;
static NSUserInterfaceTheme *PearsAquaTheme;
static NSMutableDictionary *PearsThemesByName;

@implementation NSUserInterfaceTheme
// TODO: Populate additional names and guide rules from the platform theme
// registry when that runtime service is available.
+ (instancetype)aquaTheme
{
    @synchronized(self) {
        if (PearsAquaTheme == nil)
            PearsAquaTheme = [[self alloc] init];
        return PearsAquaTheme;
    }
}
+ (id)guideRulesForThemeName:(id)name
{
    NSString *themeName = [name isKindOfClass:[NSString class]] ? name : @"Aqua";
    if ([themeName caseInsensitiveCompare:@"Aqua"] != NSOrderedSame &&
        [themeName caseInsensitiveCompare:@"Dark Aqua"] != NSOrderedSame)
        return @{};
    return @{ @"NSLayoutConstraintStandardSpacing": @8.0,
              @"NSLayoutConstraintMinimumMargin": @8.0,
              @"NSLayoutConstraintPriorityDefaultLow": @250.0,
              @"NSLayoutConstraintPriorityDefaultHigh": @750.0 };
}
+ (instancetype)themeNamed:(NSString *)name
{
    if (![name isKindOfClass:[NSString class]] || name.length == 0)
        return nil;
    if ([name caseInsensitiveCompare:@"Aqua"] == NSOrderedSame)
        return [self aquaTheme];
    if ([name caseInsensitiveCompare:@"Dark Aqua"] == NSOrderedSame) {
        @synchronized(self) {
            if (PearsThemesByName == nil)
                PearsThemesByName = [[NSMutableDictionary alloc] init];
            NSUserInterfaceTheme *theme = PearsThemesByName[@"Dark Aqua"];
            if (theme == nil) {
                theme = [[self alloc] initWithFallbackTheme:[self aquaTheme]];
                objc_setAssociatedObject(theme, &PearsThemeNameKey, @"Dark Aqua",
                                         OBJC_ASSOCIATION_COPY_NONATOMIC);
                PearsThemesByName[@"Dark Aqua"] = theme;
            }
            return theme;
        }
    }
    return nil;
}
- (instancetype)init { return [self initWithFallbackTheme:nil]; }
- (instancetype)initWithFallbackTheme:(NSUserInterfaceTheme *)theme
{
    self = [super init];
    if (self != nil) {
        _fallbackTheme = theme;
        objc_setAssociatedObject(self, &PearsThemeNameKey,
                                 theme != nil ? [theme name] : @"Aqua",
                                 OBJC_ASSOCIATION_COPY_NONATOMIC);
    }
    return self;
}
- (id)name
{
    for (NSUserInterfaceTheme *cursor = self; cursor != nil;
         cursor = cursor->_fallbackTheme) {
        NSString *name = objc_getAssociatedObject(cursor, &PearsThemeNameKey);
        if (name.length != 0)
            return name;
    }
    return @"Aqua";
}
- (double)fallbackStandardSpacingForOrientation:(long long)orientation
{
    // NSLayoutConstraintOrientation is horizontal=0, vertical=1.
    if (orientation == 0)
        return 8.0;
    if (orientation == 1)
        return 8.0;
    return 8.0;
}
- (BOOL)resolvedValue:(double *)value forSymbolicConstant:(id)constant inConstraint:(id)constraint containerView:(id)view
{
    (void)constraint;
    (void)view;
    if (![constant isKindOfClass:[NSString class]])
        return NO;
    NSString *symbol = constant;
    double resolved = 0.0;
    BOOL known = NO;
    if ([symbol containsString:@"StandardSpacing"]) {
        resolved = [self fallbackStandardSpacingForOrientation:0];
        known = YES;
    } else if ([symbol containsString:@"MinimumMargin"]) {
        resolved = 8.0;
        known = YES;
    } else if ([symbol containsString:@"DefaultLow"]) {
        resolved = 250.0;
        known = YES;
    } else if ([symbol containsString:@"DefaultHigh"]) {
        resolved = 750.0;
        known = YES;
    } else if ([symbol containsString:@"Required"]) {
        resolved = 1000.0;
        known = YES;
    }
    if (known && value != NULL)
        *value = resolved;
    return known;
}
- (NSString *)description
{
    return [NSString stringWithFormat:@"<%@: %p; name = %@>",
        NSStringFromClass([self class]), self, self.name];
}
- (BOOL)isEqual:(id)object
{
    if (self == object)
        return YES;
    return [object isKindOfClass:[NSUserInterfaceTheme class]] &&
        [self.name isEqualToString:[object name]];
}
- (NSUInteger)hash { return [(NSString *)self.name hash]; }
@end
