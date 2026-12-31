// SPDX-License-Identifier: MIT
#import <AppKit/NSRulerView.h>
#import <AppKit/NSRulerMarker.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSScrollView.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSCursor.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSLock.h>
#import <Foundation/NSObjCRuntime.h>
#import <Foundation/NSInvocation.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSAttributedString.h>
#import <CoreText/CTFont.h>
#import <CoreText/CTLine.h>
#import <CoreText/CTStringAttributes.h>
#import <CoreGraphics/CGContext.h>
#import <objc/runtime.h>
#include <math.h>
#include <float.h>

@interface NSScrollView (PearsRulerLayout)
- (void)tile;
@end

@interface NSThread : NSObject
+ (BOOL)isMainThread;
@end

@interface NSRulerView (PearsRulerViewAccessibilityPrivate)
- (void)_showAccessibilityMenuForMarker:(NSRulerMarker *)marker;
@end

static char PearsRulerViewClientKey;
static char PearsRulerViewMarkersKey;
static char PearsRulerViewAccessoryKey;
static char PearsRulerViewOriginKey;
static char PearsRulerViewRuleThicknessKey;
static char PearsRulerViewMarkerThicknessKey;
static char PearsRulerViewAccessoryThicknessKey;
static char PearsRulerViewOrientationKey;
static char PearsRulerViewScrollViewKey;
static char PearsRulerViewNumericIndicatorKey;

@interface PearsRulerViewAccessibilityPanelController : NSObject
@property(nonatomic, weak) NSRulerView *ruler;
@property(nonatomic, strong) NSRulerMarker *selectedMarker;
@property(nonatomic) BOOL presented;
- (void)presentForMarker:(NSRulerMarker *)marker ruler:(NSRulerView *)ruler;
- (void)presentForMarker:(NSRulerMarker *)marker;
- (void)setSelectedMarkerLocation:(double)location;
- (void)removeSelectedMarker:(id)sender;
@end

@implementation PearsRulerViewAccessibilityPanelController
- (void)presentForMarker:(NSRulerMarker *)marker ruler:(NSRulerView *)ruler
{
    self.ruler = ruler;
    [self presentForMarker:marker];
    if (marker == nil)
        return;

    NSMenu *actions = [[NSMenu alloc] initWithTitle:@"Ruler Marker"];
    NSMenuItem *remove = [actions addItemWithTitle:@"Remove Marker"
        action:@selector(removeSelectedMarker:) keyEquivalent:@""];
    remove.target = self;
    remove.enabled = marker.isRemovable;
    NSWindow *window = ruler.window;
    if (window == nil)
        return;

    NSPoint anchor = ruler.orientation == 0 ?
        NSMakePoint(marker.markerLocation, ruler.baselineLocation) :
        NSMakePoint(ruler.baselineLocation, marker.markerLocation);
    NSPoint screenPoint = [window convertPointToScreen:
        [ruler convertPoint:anchor toView:nil]];
    // The presented state is retained even if a backend declines popup
    // presentation, giving accessibility clients a stable headless fallback.
    [actions popUpMenuPositioningItem:nil atLocation:screenPoint inView:nil];
}
- (void)presentForMarker:(NSRulerMarker *)marker
{
    self.selectedMarker = marker;
    self.presented = marker != nil;
}
- (void)setSelectedMarkerLocation:(double)location
{
    if (self.presented && isfinite(location))
        self.selectedMarker.markerLocation = location;
}
- (void)removeSelectedMarker:(id)sender
{
    (void)sender;
    NSRulerMarker *marker = self.selectedMarker;
    if (self.presented && marker.isRemovable)
        [self.ruler removeMarker:marker];
    self.presented = NO;
    self.selectedMarker = nil;
}
@end
static NSMutableDictionary *PearsRulerUnitRegistry;
static NSLock *PearsRulerUnitRegistryLock;

static double PearsRulerUnitToPoints(NSString *unitName)
{
    if ([unitName isEqualToString:@"Inches"])
        return 72.0;
    if ([unitName isEqualToString:@"Centimeters"])
        return 72.0 / 2.54;
    if ([unitName isEqualToString:@"Picas"])
        return 12.0;
    if ([unitName isEqualToString:@"Points"])
        return 1.0;
    return 0.0;
}

static NSDictionary *PearsRulerUnitRegistration(NSString *name)
{
    if (name == nil)
        return nil;
    [PearsRulerUnitRegistryLock lock];
    NSDictionary *registration = PearsRulerUnitRegistry[name];
    [PearsRulerUnitRegistryLock unlock];
    if (registration != nil)
        return registration;
    double factor = PearsRulerUnitToPoints(name);
    if (factor <= 0.0)
        return nil;
    return @{
        @"abbreviation": name,
        @"factor": @(factor),
        @"stepUp": @[@1.0, @2.0, @5.0, @10.0],
        @"stepDown": @[@1.0, @2.0, @5.0, @10.0]
    };
}

static double PearsRulerRegisteredMajorUnitStep(NSDictionary *registration)
{
    double factor = [registration[@"factor"] doubleValue];
    double desired = 64.0 / factor;
    NSArray *stepUpCycle = registration[@"stepUp"];
    NSArray *stepDownCycle = registration[@"stepDown"];
    double power = pow(10.0, floor(log10(desired)));
    double best = desired;
    double bestDistance = DBL_MAX;
    for (NSArray *cycle in @[stepUpCycle, stepDownCycle]) {
        if (cycle.count == 0)
            continue;
        double cyclePower = power;
        double first = [cycle.firstObject doubleValue];
        if (!isfinite(first) || first <= 0.0)
            continue;
        for (NSUInteger adjustment = 0; adjustment < 3; adjustment++) {
            for (NSNumber *multiplier in cycle) {
                double candidate = multiplier.doubleValue * cyclePower;
                if (!isfinite(candidate) || candidate <= 0.0)
                    continue;
                double distance = fabs(log(candidate * factor / 64.0));
                if (distance < bestDistance) {
                    best = candidate;
                    bestDistance = distance;
                }
            }
            cyclePower *= 10.0;
        }
        cyclePower = power / 10.0;
        for (NSUInteger adjustment = 0; adjustment < 2 && cyclePower > 0.0;
             adjustment++) {
            for (NSNumber *multiplier in cycle) {
                double candidate = multiplier.doubleValue * cyclePower;
                if (!isfinite(candidate) || candidate <= 0.0)
                    continue;
                double distance = fabs(log(candidate * factor / 64.0));
                if (distance < bestDistance) {
                    best = candidate;
                    bestDistance = distance;
                }
            }
            cyclePower /= 10.0;
        }
    }
    if (bestDistance == DBL_MAX)
        return desired;
    return best;
}

static double PearsRulerClientAxisScale(NSView *clientView, BOOL horizontal)
{
    if (clientView == nil)
        return 1.0;
    NSRect frame = clientView.frame;
    NSRect bounds = clientView.bounds;
    double frameLength = horizontal ? frame.size.width : frame.size.height;
    double boundsLength = horizontal ? bounds.size.width : bounds.size.height;
    if (!isfinite(frameLength) || !isfinite(boundsLength) ||
        frameLength <= 0.0 || boundsLength <= 0.0)
        return 1.0;
    double scale = frameLength / boundsLength;
    return isfinite(scale) && scale > 0.0 ? scale : 1.0;
}

static CTLineRef PearsRulerCreateLabel(NSString *string)
{
    if (string.length == 0)
        return NULL;
    CTFontRef font = CTFontCreateUIFontForLanguage(kCTFontUIFontSystem, 9.0, NULL);
    if (font == NULL)
        return NULL;
    NSDictionary *attributes = @{
        (__bridge id)kCTFontAttributeName: (__bridge id)font
    };
    NSAttributedString *attributed = [[NSAttributedString alloc]
        initWithString:string attributes:attributes];
    CTLineRef line = CTLineCreateWithAttributedString(
        (__bridge CFAttributedStringRef)attributed);
    CFRelease(font);
    return line;
}

@implementation NSRulerView

+ (void)registerUnitWithName:(NSString *)name
                abbreviation:(NSString *)abbreviation
  unitToPointsConversionFactor:(double)factor
                  stepUpCycle:(NSArray *)stepUpCycle
                stepDownCycle:(NSArray *)stepDownCycle
{
    if (name.length == 0 || abbreviation.length == 0 || !isfinite(factor) ||
        factor <= 0.0 || ![stepUpCycle isKindOfClass:[NSArray class]] ||
        ![stepDownCycle isKindOfClass:[NSArray class]] ||
        stepUpCycle.count == 0 || stepDownCycle.count == 0)
        return;
    for (id value in [stepUpCycle arrayByAddingObjectsFromArray:stepDownCycle]) {
        if (![value isKindOfClass:[NSNumber class]] ||
            !isfinite([value doubleValue]) || [value doubleValue] <= 0.0)
            return;
    }
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        PearsRulerUnitRegistryLock = [[NSLock alloc] init];
    });
    [PearsRulerUnitRegistryLock lock];
    if (PearsRulerUnitRegistry == nil)
        PearsRulerUnitRegistry = [[NSMutableDictionary alloc] init];
    PearsRulerUnitRegistry[[name copy]] = @{
        @"abbreviation": [abbreviation copy],
        @"factor": @(factor),
        @"stepUp": [stepUpCycle copy],
        @"stepDown": [stepDownCycle copy]
    };
    [PearsRulerUnitRegistryLock unlock];
}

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
    if (_scrollView == scrollView)
        return;
    _scrollView = scrollView;
    [self _syncOriginFromClientView];
    [self _layoutAccessoryView];
    [self setNeedsDisplay:YES];
}

- (void)_syncOriginFromClientView
{
    NSView *client = self.clientView;
    if (client == nil)
        return;
    NSRect visible = client.visibleRect;
    double origin = self.orientation == 0 ? visible.origin.x : visible.origin.y;
    double scale = PearsRulerClientAxisScale(client, self.orientation == 0);
    if (isfinite(origin) && isfinite(scale) && scale > 0.0)
        [self setOriginOffset:origin * scale];
}

- (unsigned long long)orientation
{
    (void)PearsRulerViewOrientationKey;
    return _orientation;
}

- (void)setOrientation:(unsigned long long)orientation
{
    if (_orientation == orientation)
        return;
    _orientation = orientation;
    [self _syncOriginFromClientView];
    [self _layoutAccessoryView];
    [self setNeedsDisplay:YES];
}

- (void)layout
{
    [super layout];
    [self _layoutAccessoryView];
}

- (void)setFrameSize:(NSSize)size
{
    [super setFrameSize:size];
    [self _layoutAccessoryView];
}

- (NSString *)measurementUnits { return _units; }
- (void)setMeasurementUnits:(NSString *)units
{
    NSString *candidate = [units copy] ?: @"";
    if (_units == candidate || [_units isEqualToString:candidate])
        return;
    _units = candidate;
    _cachedHashDict = nil;
    [self setNeedsDisplay:YES];
}

- (NSView *)clientView
{
    (void)PearsRulerViewClientKey;
    return _clientView;
}

- (void)setClientView:(NSView *)view
{
    if (_clientView == view)
        return;
    _clientView = view;
    _cachedHashDict = nil;
    [self.scrollView tile];
    [self _syncOriginFromClientView];
    [self _layoutAccessoryView];
    [self setNeedsDisplay:YES];
}

- (NSArray *)markers
{
    (void)PearsRulerViewMarkersKey;
    return _markers ?: @[];
}

- (void)setMarkers:(NSArray *)markers
{
    NSMutableArray *replacement = [[NSMutableArray alloc] init];
    for (id marker in markers) {
        if ([marker isKindOfClass:[NSRulerMarker class]] &&
            isfinite([(NSRulerMarker *)marker markerLocation]) &&
            [replacement indexOfObjectIdenticalTo:marker] == NSNotFound)
            [replacement addObject:marker];
    }
    _markers = replacement;
    _cachedHashDict = nil;
    [self.scrollView tile];
    [self setNeedsDisplay:YES];
}

- (void)addMarker:(id)marker
{
    // NSRulerMarker positions are ruler-space coordinates. Reject foreign
    // objects and non-finite positions before they can poison marker layout.
    if (![marker isKindOfClass:[NSRulerMarker class]] ||
        !isfinite([(NSRulerMarker *)marker markerLocation]))
        return;
    if (_markers == nil)
        _markers = [[NSMutableArray alloc] init];
    if ([_markers indexOfObjectIdenticalTo:marker] != NSNotFound)
        return;
    [_markers addObject:marker];
    _cachedHashDict = nil;
    [self.scrollView tile];
    [self setNeedsDisplay:YES];
    [[NSNotificationCenter defaultCenter]
        postNotificationName:@"NSRulerViewDidAddMarkerNotification"
                      object:self userInfo:@{ @"marker": marker }];
}

- (void)removeMarker:(id)marker
{
    if (marker == nil || _markers == nil)
        return;
    NSUInteger index = [_markers indexOfObjectIdenticalTo:marker];
    if (index == NSNotFound)
        return;
    [_markers removeObjectAtIndex:index];
    if (_draggingMarker == marker)
        _draggingMarker = nil;
    if (objc_getAssociatedObject(self, &PearsRulerViewNumericIndicatorKey) != nil) {
        objc_setAssociatedObject(self, &PearsRulerViewNumericIndicatorKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [NSCursor.arrowCursor set];
    }
    _cachedHashDict = nil;
    [self.scrollView tile];
    [self setNeedsDisplay:YES];
    [[NSNotificationCenter defaultCenter]
        postNotificationName:@"NSRulerViewDidRemoveMarkerNotification"
                      object:self userInfo:@{ @"marker": marker }];
}

- (NSView *)accessoryView
{
    (void)PearsRulerViewAccessoryKey;
    return _accessoryView;
}

- (void)setAccessoryView:(NSView *)view
{
    if (_accessoryView == view)
        return;
    if (_accessoryView.superview == self)
        [_accessoryView removeFromSuperview];
    _accessoryView = view;
    if (view != nil && view.superview != self)
        [self addSubview:view];
    [self _layoutAccessoryView];
    [self setNeedsDisplay:YES];
}

- (double)originOffset
{
    (void)PearsRulerViewOriginKey;
    return _originOffset;
}

- (void)setOriginOffset:(double)value
{
    if (!isfinite(value) || _originOffset == value)
        return;
    _originOffset = value;
    _cachedHashDict = nil;
    [self setNeedsDisplay:YES];
}

- (double)_locationFromUnitsValue:(double)value
{
    NSRect clientBounds = self.clientView != nil ? self.clientView.bounds : NSZeroRect;
    double clientOrigin = self.orientation == 0 ? clientBounds.origin.x : clientBounds.origin.y;
    double rulerOrigin = self.orientation == 0 ? self.bounds.origin.x : self.bounds.origin.y;
    double conversion = PearsRulerClientAxisScale(self.clientView, self.orientation == 0);
    if (!isfinite(value) || !isfinite(clientOrigin) || !isfinite(rulerOrigin) ||
        !isfinite(conversion) || conversion <= 0.0)
        return 0.0;
    double location = rulerOrigin + (clientOrigin + value) * conversion;
    return isfinite(location) ? location : 0.0;
}

- (double)_unitsForRulerLocation:(double)location
{
    NSRect clientBounds = self.clientView != nil ? self.clientView.bounds : NSZeroRect;
    double clientOrigin = self.orientation == 0 ? clientBounds.origin.x : clientBounds.origin.y;
    double rulerOrigin = self.orientation == 0 ? self.bounds.origin.x : self.bounds.origin.y;
    double conversion = PearsRulerClientAxisScale(self.clientView, self.orientation == 0);
    if (!isfinite(location) || !isfinite(clientOrigin) || !isfinite(rulerOrigin) ||
        !isfinite(conversion) || conversion <= 0.0)
        return 0.0;
    double value = (location - rulerOrigin) / conversion - clientOrigin;
    return isfinite(value) ? value : 0.0;
}

- (double)ruleThickness
{
    (void)PearsRulerViewRuleThicknessKey;
    return _ruleThickness;
}

- (void)setRuleThickness:(double)value
{
    if (!isfinite(value) || value < 0.0)
        return;
    if (_ruleThickness == value)
        return;
    _ruleThickness = value;
    _cachedHashDict = nil;
    NSScrollView *scrollView = self.scrollView;
    [scrollView tile];
    [self setNeedsDisplay:YES];
}

- (double)reservedThicknessForMarkers
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsRulerViewMarkerThicknessKey);
    return value != nil ? value.doubleValue : _thicknessForMarkers;
}

- (void)setReservedThicknessForMarkers:(double)value
{
    if (!isfinite(value) || value < 0.0)
        return;
    if (_thicknessForMarkers == value)
        return;
    _thicknessForMarkers = value;
    objc_setAssociatedObject(self, &PearsRulerViewMarkerThicknessKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _cachedHashDict = nil;
    NSScrollView *scrollView = self.scrollView;
    [scrollView tile];
    [self setNeedsDisplay:YES];
}

- (double)reservedThicknessForAccessoryView
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsRulerViewAccessoryThicknessKey);
    return value != nil ? value.doubleValue : _thicknessForAccessoryView;
}

- (void)setReservedThicknessForAccessoryView:(double)value
{
    if (!isfinite(value) || value < 0.0 || _thicknessForAccessoryView == value)
        return;
    _thicknessForAccessoryView = value;
    objc_setAssociatedObject(self, &PearsRulerViewAccessoryThicknessKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _cachedHashDict = nil;
    NSScrollView *scrollView = self.scrollView;
    [scrollView tile];
    [self _layoutAccessoryView];
    [self setNeedsDisplay:YES];
}

- (void)_layoutAccessoryView
{
    NSView *view = self.accessoryView;
    if (view == nil || view.superview != self)
        return;

    NSRect bounds = self.bounds;
    double availableThickness = self.orientation == 0 ?
        bounds.size.height : bounds.size.width;
    double thickness = self.reservedThicknessForAccessoryView;
    if (!isfinite(availableThickness) || availableThickness < 0.0)
        availableThickness = 0.0;
    if (!isfinite(thickness) || thickness < 0.0)
        thickness = 0.0;
    thickness = fmin(thickness, availableThickness);

    if (self.orientation == 0) {
        [view setFrame:NSMakeRect(bounds.origin.x, bounds.origin.y,
                                  bounds.size.width, thickness)];
    } else {
        [view setFrame:NSMakeRect(bounds.origin.x, bounds.origin.y,
                                  thickness, bounds.size.height)];
    }
}

- (double)baselineLocation
{
    NSPoint origin = self.bounds.origin;
    return self.orientation == 0 ? origin.y : origin.x;
}

- (double)requiredThickness
{
    double accessoryThickness = self.reservedThicknessForAccessoryView;
    double markerThickness = 0.0;
    for (NSRulerMarker *marker in self.markers)
        markerThickness = fmax(markerThickness, marker.thicknessRequiredInRuler);
    double rulerThickness = fmax(self.ruleThickness,
        fmax(self.reservedThicknessForMarkers, markerThickness));
    return accessoryThickness + rulerThickness;
}

- (signed char)isFlipped
{
    if (self.orientation == 0)
        return 1;
    NSScrollView *scrollView = self.scrollView;
    return scrollView != nil ? (signed char)scrollView.isFlipped : 0;
}

- (void)drawHashMarksAndLabelsInRect:(NSRect)dirtyRect
{
    NSRect bounds = self.bounds;
    if (!isfinite(bounds.origin.x) || !isfinite(bounds.origin.y) ||
        !isfinite(bounds.size.width) || !isfinite(bounds.size.height) ||
        bounds.size.width <= 0.0 || bounds.size.height <= 0.0 ||
        !isfinite(dirtyRect.origin.x) || !isfinite(dirtyRect.origin.y) ||
        !isfinite(dirtyRect.size.width) || !isfinite(dirtyRect.size.height) ||
        dirtyRect.size.width <= 0.0 || dirtyRect.size.height <= 0.0)
        return;

    CGContextRef context = [NSGraphicsContext currentContext].CGContext;
    NSDictionary *unitRegistration = PearsRulerUnitRegistration(self.measurementUnits);
    double unitToPoints = [unitRegistration[@"factor"] doubleValue];
    if (context == NULL || unitToPoints <= 0.0)
        return;

    BOOL horizontal = self.orientation == 0;
    double clientScale = PearsRulerClientAxisScale(self.clientView, horizontal);
    double axisStart = horizontal ? CGRectGetMinX(bounds) : CGRectGetMinY(bounds);
    double axisEnd = horizontal ? CGRectGetMaxX(bounds) : CGRectGetMaxY(bounds);
    double axisLength = axisEnd - axisStart;
    double origin = axisStart + self.originOffset;
    double unitStep = PearsRulerRegisteredMajorUnitStep(unitRegistration);
    double majorStep = unitToPoints * unitStep * clientScale;
    double minimumHashSpacing = horizontal ? 5.0 : 4.0;
    double labelSpacing = horizontal ? 36.0 : 42.0;
    for (NSUInteger spacingPass = 0; majorStep < labelSpacing &&
         majorStep > 0.0 && spacingPass < 64; spacingPass++) {
        unitStep *= 2.0;
        majorStep = unitToPoints * unitStep * clientScale;
    }
    double minorStep = fmax(minimumHashSpacing, majorStep * 0.25);
    if (!isfinite(axisLength) || axisLength <= 0.0 ||
        !isfinite(origin) || !isfinite(majorStep) || majorStep <= 0.0 ||
        !isfinite(minorStep) || minorStep <= 0.0)
        return;

    double thickness = self.ruleThickness;
    if (!isfinite(thickness) || thickness <= 0.0)
        thickness = 16.0;
    thickness = fmin(thickness, horizontal ? bounds.size.height : bounds.size.width);
    if (thickness <= 0.0)
        return;

    double firstTickValue = ceil((axisStart - origin) / minorStep);
    double lastTickValue = floor((axisEnd - origin) / minorStep);
    if (!isfinite(firstTickValue) || !isfinite(lastTickValue) ||
        firstTickValue > lastTickValue)
        return;
    if (lastTickValue - firstTickValue > 8192.0)
        lastTickValue = firstTickValue + 8192.0;

    CGContextSaveGState(context);
    CGContextClipToRect(context, NSRectToCGRect(NSIntersectionRect(bounds, dirtyRect)));
    CGContextSetRGBFillColor(context, 0.22, 0.22, 0.22, 1.0);

    double baseline = self.baselineLocation;
    double labelInset = fmin(thickness, 9.0);
    for (double tickIndex = firstTickValue; tickIndex <= lastTickValue; tickIndex += 1.0) {
        double position = origin + tickIndex * minorStep;
        double majorTickIndex = (position - origin) / majorStep;
        long long subdivision = (long long)fmod(fabs(majorTickIndex * 4.0), 4.0);
        BOOL major = subdivision == 0;
        BOOL halfway = subdivision == 2;
        double tickLength = major ? fmin(8.0, thickness * 0.55) :
            (halfway ? fmin(5.0, thickness * 0.38) : fmin(3.0, thickness * 0.22));
        if (horizontal) {
            CGContextFillRect(context, CGRectMake(position, baseline,
                0.75, tickLength));
        } else {
            CGContextFillRect(context, CGRectMake(baseline, position,
                tickLength, 0.75));
        }

        if (!major)
            continue;
        double unitValue = majorTickIndex * unitStep;
        NSString *abbreviation = unitRegistration[@"abbreviation"];
        NSString *label = [NSString stringWithFormat:@"%.4g %@",
                           unitValue, abbreviation ?: @""];
        CTLineRef line = PearsRulerCreateLabel(label);
        if (line == NULL)
            continue;
        if (horizontal) {
            CGContextSetTextPosition(context, position + 1.5,
                self.isFlipped ? baseline + labelInset : baseline - labelInset);
        } else {
            CGContextSaveGState(context);
            double labelSide = self.isFlipped ? 1.0 : -1.0;
            CGContextTranslateCTM(context, baseline + labelSide * labelInset, position + 1.5);
            CGContextRotateCTM(context, labelSide * M_PI_2);
            CGContextSetTextPosition(context, 0.0, 0.0);
        }
        CTLineDraw(line, context);
        if (!horizontal)
            CGContextRestoreGState(context);
        CFRelease(line);
    }
    CGContextRestoreGState(context);
}

- (void)drawRect:(NSRect)dirtyRect
{
    [self drawHashMarksAndLabelsInRect:dirtyRect];
    [self drawMarkersInRect:dirtyRect];
    NSNumber *numericLocation = objc_getAssociatedObject(
        self, &PearsRulerViewNumericIndicatorKey);
    if (numericLocation != nil && isfinite(numericLocation.doubleValue)) {
        BOOL horizontal = self.orientation == 0;
        NSString *text = [NSString stringWithFormat:@"%.4g",
            [self _unitsForRulerLocation:numericLocation.doubleValue]];
        CTLineRef line = PearsRulerCreateLabel(text);
        if (line != NULL) {
            CGContextRef context = [NSGraphicsContext currentContext].CGContext;
            if (context != NULL) {
                CGContextSaveGState(context);
                CGContextSetRGBFillColor(context, 0.08, 0.08, 0.08, 1.0);
                double baseline = self.baselineLocation;
                if (horizontal) {
                    CGContextSetTextPosition(context, numericLocation.doubleValue + 5.0,
                        self.isFlipped ? baseline + 11.0 : baseline - 12.0);
                } else {
                    double side = self.isFlipped ? 1.0 : -1.0;
                    CGContextTranslateCTM(context,
                        baseline + side * 12.0, numericLocation.doubleValue + 5.0);
                    CGContextRotateCTM(context, side * M_PI_2);
                    CGContextSetTextPosition(context, 0.0, 0.0);
                }
                CTLineDraw(line, context);
                CGContextRestoreGState(context);
            }
            CFRelease(line);
        }
    }
}

- (void)drawMarkersInRect:(NSRect)dirtyRect
{
    CGContextRef context = [NSGraphicsContext currentContext].CGContext;
    if (context == NULL)
        return;
    BOOL horizontal = self.orientation == 0;
    CGContextSaveGState(context);
    CGContextClipToRect(context, NSRectToCGRect(NSIntersectionRect(self.bounds, dirtyRect)));
    CGContextSetRGBFillColor(context, 0.18, 0.35, 0.68, 1.0);
    for (NSRulerMarker *marker in self.markers) {
        if (![marker isKindOfClass:[NSRulerMarker class]] ||
            !isfinite(marker.markerLocation))
            continue;
        NSRect imageRect = marker.imageRectInRuler;
        if (marker.image != nil) {
            NSRect destination = imageRect;
            double delta = marker.markerLocation -
                (horizontal ? NSMidX(imageRect) : NSMidY(imageRect));
            if (horizontal)
                destination.origin.x += delta;
            else
                destination.origin.y += delta;
            [marker.image drawInRect:destination fromRect:NSZeroRect
                operation:2 fraction:1.0];
        } else {
            double baseline = self.baselineLocation;
            if (horizontal)
                CGContextFillRect(context, CGRectMake(marker.markerLocation - 3.0,
                    baseline, 7.0, fmax(4.0, self.reservedThicknessForMarkers)));
            else
                CGContextFillRect(context, CGRectMake(baseline,
                    marker.markerLocation - 3.0,
                    fmax(4.0, self.reservedThicknessForMarkers), 7.0));
        }
    }
    CGContextRestoreGState(context);
}

- (NSRulerMarker *)_markerHitTest:(NSPoint)point
{
    for (NSRulerMarker *marker in [self.markers reverseObjectEnumerator]) {
        if (![marker isKindOfClass:[NSRulerMarker class]])
            continue;
        NSRect rect = marker.imageRectInRuler;
        BOOL horizontal = self.orientation == 0;
        double axisCenter = horizontal ? NSMidX(rect) : NSMidY(rect);
        double delta = marker.markerLocation - axisCenter;
        if (horizontal)
            rect.origin.x += delta;
        else
            rect.origin.y += delta;
        if (NSPointInRect(point, NSInsetRect(rect, -3.0, -3.0)))
            return marker;
        NSRect fallback = horizontal ?
            NSMakeRect(marker.markerLocation - 4.0, self.bounds.origin.y, 8.0,
                       self.bounds.size.height) :
            NSMakeRect(self.bounds.origin.x, marker.markerLocation - 4.0,
                       self.bounds.size.width, 8.0);
        if (NSPointInRect(point, fallback))
            return marker;
    }
    return nil;
}

- (void)mouseDown:(NSEvent *)event
{
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    NSRulerMarker *marker = [self _markerHitTest:point];
    if (marker == nil) {
        NSView *client = self.clientView;
        SEL addSelector = NSSelectorFromString(@"rulerView:willAddMarker:atPoint:");
        if (client != nil && [client respondsToSelector:addSelector]) {
            NSRulerMarker *candidate = [[NSRulerMarker alloc]
                initWithRulerView:self markerLocation:(self.orientation == 0 ?
                    point.x : point.y) image:nil imageOrigin:NSZeroPoint];
            NSMethodSignature *signature = [client methodSignatureForSelector:addSelector];
            if (signature != nil && signature.numberOfArguments == 5) {
                NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
                invocation.target = client;
                invocation.selector = addSelector;
                NSRulerView *__unsafe_unretained rulerArgument = self;
                NSRulerMarker *__unsafe_unretained markerArgument = candidate;
                NSPoint pointArgument = point;
                [invocation setArgument:&rulerArgument atIndex:2];
                [invocation setArgument:&markerArgument atIndex:3];
                [invocation setArgument:&pointArgument atIndex:4];
                [invocation invoke];
                BOOL accepted = YES;
                if (signature.methodReturnLength == sizeof(BOOL))
                    [invocation getReturnValue:&accepted];
                if (accepted && candidate.ruler == self) {
                    [self addMarker:candidate];
                    marker = candidate;
                }
            }
        }
        if (marker == nil) {
            [super mouseDown:event];
            return;
        }
    }
    if (!marker.isMovable || marker.isPinned)
        return;
    if (![self trackMarker:marker withMouseEvent:event]) {
        _draggingMarker = nil;
        return;
    }
    NSPoint downPoint = point;
    BOOL crossedDragThreshold = NO;
    for (;;) {
        NSEvent *next = [[NSApplication sharedApplication]
            nextEventMatchingMask:NSEventMaskAny untilDate:nil
            inMode:@"NSEventTracking" dequeue:YES];
        if (next == nil)
            break;
        if (next.type == NSEventTypeLeftMouseDragged &&
            !crossedDragThreshold) {
            NSPoint currentPoint =
                [self convertPoint:next.locationInWindow fromView:nil];
            double dx = currentPoint.x - downPoint.x;
            double dy = currentPoint.y - downPoint.y;
            if (dx * dx + dy * dy < 9.0)
                continue;
            crossedDragThreshold = YES;
        }
        [self trackMarker:marker withMouseEvent:next];
        if (next.type == NSEventTypeLeftMouseUp)
            break;
    }
    _draggingMarker = nil;
    [self setNeedsDisplay:YES];
}

- (void)rightMouseDown:(NSEvent *)event
{
    if (event == nil) {
        NSRulerMarker *marker = _draggingMarker;
        if (marker != nil && marker.isRemovable)
            [self removeMarker:marker];
        return;
    }
    NSRulerMarker *marker = [self _markerHitTest:
        [self convertPoint:event.locationInWindow fromView:nil]];
    if (marker != nil && marker.isRemovable) {
        NSView *client = self.clientView;
        SEL removeSelector = NSSelectorFromString(@"rulerView:didRemoveMarker:");
        if (client != nil && [client respondsToSelector:removeSelector]) {
            NSMethodSignature *signature = [client methodSignatureForSelector:removeSelector];
            if (signature != nil && signature.numberOfArguments == 4) {
                NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
                invocation.target = client;
                invocation.selector = removeSelector;
                NSRulerView *__unsafe_unretained rulerArgument = self;
                NSRulerMarker *__unsafe_unretained markerArgument = marker;
                [invocation setArgument:&rulerArgument atIndex:2];
                [invocation setArgument:&markerArgument atIndex:3];
                [invocation invoke];
            }
        }
        [self removeMarker:marker];
        return;
    }
    [super rightMouseDown:event];
}

- (void)_addMarker:(NSRulerMarker *)marker
{
    if (![marker isKindOfClass:[NSRulerMarker class]])
        return;
    [self addMarker:marker];
}

- (void)_cancelAddMarker:(NSRulerMarker *)marker
{
    [self removeMarker:marker];
}

- (signed char)trackMarker:(NSRulerMarker *)marker withMouseEvent:(NSEvent *)event
{
    if (marker == nil || event == nil ||
        [self.markers indexOfObjectIdenticalTo:marker] == NSNotFound)
        return 0;
    if (event.type == NSEventTypeLeftMouseDown) {
        if (!marker.isMovable || marker.isPinned)
            return 0;
        _draggingMarker = marker;
        objc_setAssociatedObject(self, &PearsRulerViewNumericIndicatorKey,
                                 @(marker.markerLocation),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [NSCursor.closedHandCursor set];
        return [marker trackMouse:event adding:1];
    }
    if (_draggingMarker != marker)
        return 0;
    double oldLocation = marker.markerLocation;
    signed char handled = [marker trackMouse:event adding:0];
    if (marker.markerLocation != oldLocation) {
        NSView *client = self.clientView;
        SEL movedSelector = NSSelectorFromString(@"rulerView:didMoveMarker:");
        if (client != nil && [client respondsToSelector:movedSelector]) {
            NSMethodSignature *signature =
                [client methodSignatureForSelector:movedSelector];
            if (signature != nil && signature.numberOfArguments == 4) {
                NSInvocation *invocation =
                    [NSInvocation invocationWithMethodSignature:signature];
                invocation.target = client;
                invocation.selector = movedSelector;
                NSRulerView *__unsafe_unretained rulerArgument = self;
                NSRulerMarker *__unsafe_unretained markerArgument = marker;
                [invocation setArgument:&rulerArgument atIndex:2];
                [invocation setArgument:&markerArgument atIndex:3];
                [invocation invoke];
            }
        }
        [[NSNotificationCenter defaultCenter]
            postNotificationName:@"NSRulerViewDidMoveMarkerNotification"
                          object:self
                        userInfo:@{ @"marker": marker }];
    }
    objc_setAssociatedObject(self, &PearsRulerViewNumericIndicatorKey,
                             @(marker.markerLocation), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (!marker.isDragging || event.type == NSEventTypeLeftMouseUp)
    {
        _draggingMarker = nil;
        [NSCursor.arrowCursor set];
        objc_setAssociatedObject(self, &PearsRulerViewNumericIndicatorKey,
                                 nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    [self setNeedsDisplay:YES];
    return handled;
}

- (id)accessibilityRoleAttribute { return @"AXRuler"; }
- (id)accessibilityAttributeNames
{
    return @[@"AXRole", @"AXChildren", @"AXOrientation", @"AXUnits",
             @"AXUnitDescription", @"AXMarkerUIElements", @"AXValue",
             @"AXHelp"];
}
- (id)accessibilityChildrenAttribute { return self.markers; }
- (id)accessibilityMarkerUIElementsAttribute { return self.markers; }
- (id)accessibilityOrientationAttribute
{
    return self.orientation == 0 ? @"AXHorizontalOrientation" : @"AXVerticalOrientation";
}
- (id)accessibilityUnitsAttribute { return self.measurementUnits; }
- (id)accessibilityUnitDescriptionAttribute
{
    NSDictionary *registration = PearsRulerUnitRegistration(self.measurementUnits);
    return registration[@"abbreviation"] ?: self.measurementUnits;
}
- (id)accessibilityMinValueAttribute { return @0.0; }
- (id)accessibilityMaxValueAttribute
{
    NSRect bounds = self.clientView.bounds;
    return @(self.orientation == 0 ? NSMaxX(bounds) : NSMaxY(bounds));
}
- (id)accessibilityActionNames { return @[@"AXShowMenu"]; }
- (id)accessibilityActionDescription:(id)action
{
    return [action isEqual:@"AXShowMenu"] ? @"Show ruler marker actions" : nil;
}
- (id)accessibilityHitTest:(NSPoint)point
{
    NSRulerMarker *marker = [self _markerHitTest:[self convertPoint:point fromView:nil]];
    return marker ?: self;
}
- (id)accessibilityPositionOfChild:(id)child
{
    if (![child isKindOfClass:[NSRulerMarker class]])
        return nil;
    NSRulerMarker *marker = child;
    NSPoint point = self.orientation == 0 ?
        NSMakePoint(marker.markerLocation, self.baselineLocation) :
        NSMakePoint(self.baselineLocation, marker.markerLocation);
    return [NSValue valueWithPoint:point];
}
- (id)accessibilitySizeOfChild:(id)child
{
    if (![child isKindOfClass:[NSRulerMarker class]])
        return nil;
    NSRect rect = [(NSRulerMarker *)child imageRectInRuler];
    if (NSIsEmptyRect(rect))
        rect = self.orientation == 0 ? NSMakeRect(0, self.baselineLocation, 1,
            self.reservedThicknessForMarkers) : NSMakeRect(self.baselineLocation, 0,
            self.reservedThicknessForMarkers, 1);
    return [NSValue valueWithSize:rect.size];
}
- (BOOL)accessibilityIsIgnored { return NO; }
- (BOOL)accessibilityIsChildrenAttributeSettable { return NO; }
- (BOOL)accessibilityIsMarkerUIElementsAttributeSettable { return NO; }
- (BOOL)accessibilityIsOrientationAttributeSettable { return NO; }
- (BOOL)accessibilityIsUnitsAttributeSettable { return NO; }
- (BOOL)accessibilityIsUnitDescriptionAttributeSettable { return NO; }
- (BOOL)accessibilityIsChildFocusable:(id)child
{
    return [child isKindOfClass:[NSRulerMarker class]];
}
- (void)accessibilityPerformAction:(id)action
{
    if (![action isEqual:@"AXShowMenu"])
        return;
    // AXShowMenu is a request to expose marker actions, not an implicit delete.
    // Keep the chosen marker in the ABI-reserved controller slot and let callers
    // use the standard marker lifecycle methods.
    NSRulerMarker *marker = [self _markerHitTest:NSMakePoint(
        self.orientation == 0 ? self.bounds.origin.x : self.baselineLocation,
        self.orientation == 0 ? self.baselineLocation : self.bounds.origin.y)];
    if (marker == nil)
        marker = _draggingMarker;
    if (marker == nil && self.markers.count > 0)
        marker = self.markers.firstObject;
    [self _showAccessibilityMenuForMarker:marker];
}

- (void)_showAccessibilityMenuForMarker:(NSRulerMarker *)marker
{
    if ([self.markers indexOfObjectIdenticalTo:marker] == NSNotFound)
        marker = nil;
    PearsRulerViewAccessibilityPanelController *controller =
        (PearsRulerViewAccessibilityPanelController *)_accessibilityPanelController;
    if (![controller isKindOfClass:
            [PearsRulerViewAccessibilityPanelController class]]) {
        controller = [[PearsRulerViewAccessibilityPanelController alloc] init];
        _accessibilityPanelController = controller;
    }
    [controller presentForMarker:marker ruler:self];
}

- (void)_markerGeometryDidChange
{
    _cachedHashDict = nil;
    [self.scrollView tile];
    [self setNeedsDisplay:YES];
}

- (void)viewDidEndLiveResize
{
    [self invalidateHashMarks];
    [self.scrollView tile];
    [self _layoutAccessoryView];
}

- (void)setNeedsDisplayInRect:(NSRect)rect
{
    [super setNeedsDisplayInRect:rect];
}

- (void)invalidateHashMarks
{
    _cachedHashDict = nil;
    [self setNeedsDisplay:YES];
}
@end
