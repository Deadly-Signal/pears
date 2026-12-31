// SPDX-License-Identifier: MIT
#import <AppKit/NSUserInterfaceTheme.h>
#import <Foundation/NSDictionary.h>
#import <objc/runtime.h>

static char PearsThemeNameKey;
static NSUserInterfaceTheme *PearsAquaTheme;

@implementation NSUserInterfaceTheme
// TODO: Resolve named themes, symbolic constants, and guide rules through a
// system theme registry; the local API currently has no registry source.
+ (instancetype)aquaTheme
{
    @synchronized(self) {
        if (PearsAquaTheme == nil)
            PearsAquaTheme = [[self alloc] init];
        return PearsAquaTheme;
    }
}
+ (id)guideRulesForThemeName:(id)name { (void)name; return @{}; }
- (instancetype)init { return [self initWithFallbackTheme:nil]; }
- (instancetype)initWithFallbackTheme:(NSUserInterfaceTheme *)theme
{
    self = [super init];
    if (self != nil) {
        _fallbackTheme = theme;
        objc_setAssociatedObject(self, &PearsThemeNameKey, @"Aqua",
                                 OBJC_ASSOCIATION_COPY_NONATOMIC);
    }
    return self;
}
- (id)name { return objc_getAssociatedObject(self, &PearsThemeNameKey) ?: @"Aqua"; }
- (double)fallbackStandardSpacingForOrientation:(long long)orientation
{
    (void)orientation;
    return 8.0;
}
- (BOOL)resolvedValue:(double *)value forSymbolicConstant:(id)constant inConstraint:(id)constraint containerView:(id)view
{
    (void)constant; (void)constraint; (void)view;
    if (value != NULL)
        *value = [self fallbackStandardSpacingForOrientation:0];
    return NO;
}
@end
