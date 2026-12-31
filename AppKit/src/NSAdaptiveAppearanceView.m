// SPDX-License-Identifier: MIT
#import <AppKit/NSAdaptiveAppearanceView.h>
#import <AppKit/NSAppearance.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#import <math.h>

static char PearsAdaptiveWindowServerAwareKey;
static char PearsAdaptiveGroupNameKey;

@implementation NSAdaptiveAppearanceView

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        animatesAppearanceTransitions = 1;
        lightThreshold = 0.55;
        darkThreshold = 0.45;
        _luma = 0.5;
    }
    return self;
}

- (signed char)animatesAppearanceTransitions { return animatesAppearanceTransitions; }
- (void)setAnimatesAppearanceTransitions:(signed char)value
{
    animatesAppearanceTransitions = value != 0;
}
- (signed char)windowServerAware
{
    return [objc_getAssociatedObject(self, &PearsAdaptiveWindowServerAwareKey) charValue];
}
- (void)setWindowServerAware:(signed char)value
{
    objc_setAssociatedObject(self, &PearsAdaptiveWindowServerAwareKey,
                             @(value != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSString *)groupName
{
    return objc_getAssociatedObject(self, &PearsAdaptiveGroupNameKey);
}
- (void)setGroupName:(NSString *)name
{
    objc_setAssociatedObject(self, &PearsAdaptiveGroupNameKey, [name copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (double)lightThreshold { return lightThreshold; }
- (double)darkThreshold { return darkThreshold; }
- (double)_luma { return _luma; }
- (void)set_luma:(double)value
{
    if (!isfinite(value))
        return;
    double newLuma = fmin(1.0, fmax(0.0, value));
    if (_luma == newLuma)
        return;
    _luma = newLuma;
    NSAppearanceName targetName = nil;
    BOOL isDark = [self.effectiveAppearance.name containsString:@"DarkAqua"] ||
        [self.effectiveAppearance.name hasSuffix:@"VibrantDark"];
    if (newLuma >= lightThreshold && isDark)
        targetName = NSAppearanceNameAqua;
    else if (newLuma <= darkThreshold && !isDark)
        targetName = NSAppearanceNameDarkAqua;
    if (targetName != nil)
        self.appearance = [NSAppearance appearanceNamed:targetName];
    [self setNeedsDisplay:YES];
}
- (void)backdropLayer:(id)layer didChangeLuma:(double)luma
{
    (void)layer;
    [self set_luma:luma];
}

@end
