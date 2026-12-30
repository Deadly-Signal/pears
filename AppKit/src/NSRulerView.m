// SPDX-License-Identifier: MIT
#import <AppKit/NSRulerView.h>
#import <AppKit/NSScrollView.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char PearsRulerViewClientKey;
static char PearsRulerViewMarkersKey;
static char PearsRulerViewAccessoryKey;
static char PearsRulerViewOriginKey;
static char PearsRulerViewRuleThicknessKey;
static char PearsRulerViewMarkerThicknessKey;
static char PearsRulerViewAccessoryThicknessKey;
static char PearsRulerViewOrientationKey;
static char PearsRulerViewScrollViewKey;

@implementation NSRulerView

- (instancetype)initWithScrollView:(NSScrollView *)scrollView
                        orientation:(unsigned long long)orientation
{
    self = [super init];
    if (self != nil) {
        _units = [@"Inches" copy];
        _markerLines = [[NSMutableArray alloc] init];
        self.scrollView = scrollView;
        self.orientation = orientation;
    }
    return self;
}

- (NSScrollView *)scrollView
{
    (void)PearsRulerViewScrollViewKey;
    return _scrollView;
}

- (void)setScrollView:(NSScrollView *)scrollView
{
    _scrollView = scrollView;
}

- (unsigned long long)orientation
{
    (void)PearsRulerViewOrientationKey;
    return _orientation;
}

- (void)setOrientation:(unsigned long long)orientation
{
    _orientation = orientation;
}

- (NSString *)measurementUnits { return _units; }
- (void)setMeasurementUnits:(NSString *)units { _units = [units copy] ?: @""; }

- (NSView *)clientView
{
    (void)PearsRulerViewClientKey;
    return _clientView;
}

- (void)setClientView:(NSView *)view
{
    _clientView = view;
}

- (NSArray *)markers
{
    (void)PearsRulerViewMarkersKey;
    return _markers ?: @[];
}

- (void)setMarkers:(NSArray *)markers
{
    _markers = (NSMutableArray *)([markers copy] ?: @[]);
}

- (NSView *)accessoryView
{
    (void)PearsRulerViewAccessoryKey;
    return _accessoryView;
}

- (void)setAccessoryView:(NSView *)view
{
    _accessoryView = view;
}

- (double)originOffset
{
    (void)PearsRulerViewOriginKey;
    return _originOffset;
}

- (void)setOriginOffset:(double)value
{
    _originOffset = value;
}

- (double)ruleThickness
{
    (void)PearsRulerViewRuleThicknessKey;
    return _ruleThickness;
}

- (void)setRuleThickness:(double)value
{
    _ruleThickness = value;
}

- (double)reservedThicknessForMarkers
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsRulerViewMarkerThicknessKey);
    return value != nil ? value.doubleValue : _thicknessForMarkers;
}

- (void)setReservedThicknessForMarkers:(double)value
{
    _thicknessForMarkers = value;
    objc_setAssociatedObject(self, &PearsRulerViewMarkerThicknessKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (double)reservedThicknessForAccessoryView
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsRulerViewAccessoryThicknessKey);
    return value != nil ? value.doubleValue : _thicknessForAccessoryView;
}

- (void)setReservedThicknessForAccessoryView:(double)value
{
    _thicknessForAccessoryView = value;
    objc_setAssociatedObject(self, &PearsRulerViewAccessoryThicknessKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (double)baselineLocation
{
    // TODO: Match Tahoe baseline geometry for horizontal and vertical rulers.
    return 0.0;
}

- (double)requiredThickness
{
    // TODO: Include marker, accessory, and orientation-specific ruler geometry.
    return self.ruleThickness + self.reservedThicknessForMarkers +
           self.reservedThicknessForAccessoryView;
}

- (signed char)isFlipped
{
    // TODO: Verify orientation- and client-view-dependent Tahoe behavior.
    return 1;
}

// TODO: Implement ruler drawing, unit conversion, hash marks/ticks, and marker
// geometry after the corresponding Tahoe behavior has been inspected.
@end
