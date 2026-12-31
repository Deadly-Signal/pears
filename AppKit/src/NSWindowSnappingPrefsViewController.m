// SPDX-License-Identifier: MIT
#import <AppKit/NSWindowSnappingPrefsViewController.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#import <math.h>

static char PearsSnappingPropertiesKey;
static NSDictionary *PearsSnappingDefaults(void)
{
    return @{
        @"shouldLogSnapping": @NO, @"shouldLogSnapVelocity": @NO, @"snapDistance": @12.0,
        @"magneticSnapDistance": @20.0, @"snapVelocity": @100.0, @"unsnapVelocity": @100.0,
        @"unsnapDistance": @12.0, @"unsnapDistanceMin": @4.0, @"unsnapDistanceMax": @32.0,
        @"unsnapDistanceMaxAnglePoint": @45.0, @"resnapDistance": @12.0,
        @"shouldProvideHapticFeedback": @YES, @"shouldProvideSoundFeedback": @NO,
        @"shouldProvideVisualFeedback": @YES, @"enableSnapping": @YES, @"showSnapTargets": @YES,
        @"flashSnappedToWindow": @NO, @"allowWindowDocking": @YES, @"smoothWindowMovement": @YES,
        @"instantUnsnap": @NO, @"onlySnapWhenApproaching": @NO, @"smoothWindowWithAnimation": @YES,
        @"gapBetweenWindows": @8.0, @"onlySmoothAnimateWhenNotInTheWindow": @NO,
        @"snapToObscuredWindowEdges": @NO
    };
}
@implementation NSWindowSnappingPrefsViewController
// TODO: Replace compatibility defaults/prefix with measured Tahoe preferences;
// current values are local fallback data, not asserted system defaults.
- (NSMutableDictionary *)_properties
{
    NSMutableDictionary *dict = objc_getAssociatedObject(self, &PearsSnappingPropertiesKey);
    if (dict == nil) {
        dict = [PearsSnappingDefaults() mutableCopy];
        objc_setAssociatedObject(self, &PearsSnappingPropertiesKey, dict, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return dict;
}
- (id)propertiesAsDictionary { return [[self _properties] copy]; }
- (void)resetToDefaults:(id)defaults
{
    NSMutableDictionary *properties = [PearsSnappingDefaults() mutableCopy];
    // Keep defaults for absent keys and tolerate non-numeric/unavailable values.
    if ([defaults respondsToSelector:@selector(objectForKey:)])
        for (id key in properties) {
            id value = [defaults objectForKey:[@"NSWindowSnapping." stringByAppendingString:key]];
            if ([value respondsToSelector:@selector(boolValue)] ||
                [value respondsToSelector:@selector(doubleValue)])
                properties[key] = value;
        }
    objc_setAssociatedObject(self, &PearsSnappingPropertiesKey, properties, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)_reloadProperties { (void)[self _properties]; }
- (void)_prefsChanged:(id)changed { (void)changed; [self _reloadProperties]; }
#define PEARS_BOOL_PROPERTY(NAME, SETTER) \
- (signed char)NAME { return [[self _properties][@#NAME] boolValue]; } \
- (void)SETTER:(signed char)value { [self _properties][@#NAME] = @(value != 0); }
#define PEARS_DOUBLE_PROPERTY(NAME, SETTER) \
- (double)NAME { return [[self _properties][@#NAME] doubleValue]; } \
- (void)SETTER:(double)value { if (isfinite(value)) [self _properties][@#NAME] = @(value); }
PEARS_BOOL_PROPERTY(shouldLogSnapping, setShouldLogSnapping)
PEARS_BOOL_PROPERTY(shouldLogSnapVelocity, setShouldLogSnapVelocity)
PEARS_DOUBLE_PROPERTY(snapDistance, setSnapDistance)
PEARS_DOUBLE_PROPERTY(magneticSnapDistance, setMagneticSnapDistance)
PEARS_DOUBLE_PROPERTY(snapVelocity, setSnapVelocity)
PEARS_DOUBLE_PROPERTY(unsnapVelocity, setUnsnapVelocity)
PEARS_DOUBLE_PROPERTY(unsnapDistance, setUnsnapDistance)
PEARS_DOUBLE_PROPERTY(unsnapDistanceMin, setUnsnapDistanceMin)
PEARS_DOUBLE_PROPERTY(unsnapDistanceMax, setUnsnapDistanceMax)
PEARS_DOUBLE_PROPERTY(unsnapDistanceMaxAnglePoint, setUnsnapDistanceMaxAnglePoint)
PEARS_DOUBLE_PROPERTY(resnapDistance, setResnapDistance)
PEARS_BOOL_PROPERTY(shouldProvideHapticFeedback, setShouldProvideHapticFeedback)
PEARS_BOOL_PROPERTY(shouldProvideSoundFeedback, setShouldProvideSoundFeedback)
PEARS_BOOL_PROPERTY(shouldProvideVisualFeedback, setShouldProvideVisualFeedback)
PEARS_BOOL_PROPERTY(enableSnapping, setEnableSnapping)
PEARS_BOOL_PROPERTY(showSnapTargets, setShowSnapTargets)
PEARS_BOOL_PROPERTY(flashSnappedToWindow, setFlashSnappedToWindow)
PEARS_BOOL_PROPERTY(allowWindowDocking, setAllowWindowDocking)
PEARS_BOOL_PROPERTY(smoothWindowMovement, setSmoothWindowMovement)
PEARS_BOOL_PROPERTY(instantUnsnap, setInstantUnsnap)
PEARS_BOOL_PROPERTY(onlySnapWhenApproaching, setOnlySnapWhenApproaching)
PEARS_BOOL_PROPERTY(smoothWindowWithAnimation, setSmoothWindowWithAnimation)
PEARS_DOUBLE_PROPERTY(gapBetweenWindows, setGapBetweenWindows)
PEARS_BOOL_PROPERTY(onlySmoothAnimateWhenNotInTheWindow, setOnlySmoothAnimateWhenNotInTheWindow)
PEARS_BOOL_PROPERTY(snapToObscuredWindowEdges, setSnapToObscuredWindowEdges)
#undef PEARS_BOOL_PROPERTY
#undef PEARS_DOUBLE_PROPERTY
@end
