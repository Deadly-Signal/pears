// SPDX-License-Identifier: MIT
#import <AppKit/NSSegmentedControl.h>
#import <AppKit/NSMenu.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSArray.h>
#include <math.h>
#import <objc/runtime.h>

static char PearsSegmentStyleKey;
static char PearsSegmentTrackingKey;
static char PearsSegmentSelectedIndexKey;
static char PearsSegmentSpringLoadedKey;
static char PearsSegmentDistributionKey;
static char PearsSegmentBorderedKey;
static char PearsSegmentBezelColorKey;
static char PearsSegmentHidesUnselectedLabelsKey;

static NSMutableArray *PearsSegments(NSSegmentedControl *control, BOOL create)
{
    if (control->_scAux == nil && create)
        control->_scAux = [[NSMutableArray alloc] init];
    return control->_scAux;
}

static NSMutableDictionary *PearsSegmentAt(NSSegmentedControl *control,
                                            long long index)
{
    NSMutableArray *segments = PearsSegments(control, NO);
    if (segments == nil || index < 0 || index >= (long long)segments.count)
        return nil;
    return [segments objectAtIndex:(NSUInteger)index];
}

static id PearsSegmentGet(NSSegmentedControl *control, long long index,
                          NSString *key)
{
    return PearsSegmentAt(control, index)[key];
}

static void PearsSegmentSet(NSSegmentedControl *control, long long index,
                            NSString *key, id value)
{
    NSMutableDictionary *segment = PearsSegmentAt(control, index);
    if (segment == nil)
        return;
    id oldValue = segment[key];
    if (oldValue == value || [oldValue isEqual:value])
        return;
    if (value == nil)
        [segment removeObjectForKey:key];
    else
        segment[key] = value;
    [control setNeedsDisplay:YES];
}

// Copy textual values so mutable input strings cannot alter segment state.
static void PearsSegmentSetCopied(NSSegmentedControl *control, long long index,
                                  NSString *key, NSString *value)
{
    PearsSegmentSet(control, index, key, value == nil ? nil : [value copy]);
}

@implementation NSSegmentedControl

// TODO: Render segment cells and connect pointer/keyboard tracking to selection.
- (long long)segmentCount { return (long long)[PearsSegments(self, NO) count]; }

- (void)setSegmentCount:(long long)count
{
    if (count < 0)
        count = 0;
    if (count > 4096)
        count = 4096;
    NSMutableArray *segments = PearsSegments(self, count != 0);
    if (segments == nil)
        return;
    long long oldCount = (long long)segments.count;
    while ((long long)segments.count < count)
        [segments addObject:[NSMutableDictionary dictionary]];
    while ((long long)segments.count > count)
        [segments removeLastObject];
    if (self.selectedSegment >= count)
        self.selectedSegment = -1;
    if ((long long)segments.count != oldCount)
        [self setNeedsDisplay:YES];
}

- (void)insertSegmentWithLabel:(NSString *)label atIndex:(long long)segment
                       animated:(signed char)animated
{
    (void)animated;
    NSMutableArray *segments = PearsSegments(self, YES);
    if (segment < 0 || segment > (long long)segments.count ||
        segments.count >= 4096)
        return;

    NSMutableDictionary *inserted = [NSMutableDictionary dictionary];
    if (label != nil)
        inserted[@"label"] = [label copy];
    [segments insertObject:inserted atIndex:(NSUInteger)segment];

    long long selected = self.selectedSegment;
    if (selected >= segment) {
        objc_setAssociatedObject(self, &PearsSegmentSelectedIndexKey,
                                 @(selected + 1),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    [self setNeedsDisplay:YES];
}

- (void)removeSegmentAtIndex:(long long)segment animated:(signed char)animated
{
    (void)animated;
    NSMutableArray *segments = PearsSegments(self, NO);
    if (segments == nil || segment < 0 ||
        segment >= (long long)segments.count)
        return;

    long long selected = self.selectedSegment;
    [segments removeObjectAtIndex:(NSUInteger)segment];
    if (selected == segment)
        self.selectedSegment = -1;
    else if (selected > segment)
        objc_setAssociatedObject(self, &PearsSegmentSelectedIndexKey,
                                 @(selected - 1),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (long long)selectedSegment
{
    id index = objc_getAssociatedObject(self, &PearsSegmentSelectedIndexKey);
    return index == nil ? -1 : [index longLongValue];
}

- (void)setSelectedSegment:(long long)segment
{
    if (segment < -1 || segment >= self.segmentCount)
        segment = -1;
    if (segment >= 0 && ![self isEnabledForSegment:segment])
        segment = -1;
    long long previous = self.selectedSegment;
    if (previous != segment)
        objc_setAssociatedObject(self, &PearsSegmentSelectedIndexKey, @(segment),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    BOOL flagsChanged = NO;
    for (long long index = 0; index < self.segmentCount; ++index) {
        NSMutableDictionary *state =
            [PearsSegments(self, NO) objectAtIndex:(NSUInteger)index];
        BOOL shouldBeSelected = index == segment;
        if ([state[@"selected"] boolValue] != shouldBeSelected) {
            state[@"selected"] = @(shouldBeSelected);
            flagsChanged = YES;
        }
    }
    if (previous != segment || flagsChanged)
        [self setNeedsDisplay:YES];
}

- (long long)segmentStyle
{
    return [objc_getAssociatedObject(self, &PearsSegmentStyleKey) longLongValue];
}
- (void)setSegmentStyle:(long long)value
{
    if (self.segmentStyle == value)
        return;
    objc_setAssociatedObject(self, &PearsSegmentStyleKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}
- (unsigned long long)trackingMode
{
    return [objc_getAssociatedObject(self, &PearsSegmentTrackingKey) unsignedLongLongValue];
}
- (void)setTrackingMode:(unsigned long long)value
{
    if (self.trackingMode == value)
        return;
    objc_setAssociatedObject(self, &PearsSegmentTrackingKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}
- (long long)segmentDistribution
{
    return [objc_getAssociatedObject(self, &PearsSegmentDistributionKey) longLongValue];
}
- (void)setSegmentDistribution:(long long)value
{
    if (self.segmentDistribution == value)
        return;
    objc_setAssociatedObject(self, &PearsSegmentDistributionKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}
- (signed char)hidesUnselectedLabelsWhenNecessary
{
    return [objc_getAssociatedObject(self,
                                     &PearsSegmentHidesUnselectedLabelsKey)
                boolValue];
}
- (void)setHidesUnselectedLabelsWhenNecessary:(signed char)value
{
    BOOL hidesLabels = value != 0;
    if (self.hidesUnselectedLabelsWhenNecessary == hidesLabels)
        return;
    objc_setAssociatedObject(self, &PearsSegmentHidesUnselectedLabelsKey,
                             @(hidesLabels), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}
- (signed char)isSpringLoaded
{
    return [objc_getAssociatedObject(self, &PearsSegmentSpringLoadedKey) boolValue];
}
- (void)setSpringLoaded:(signed char)value
{
    objc_setAssociatedObject(self, &PearsSegmentSpringLoadedKey, @(value != 0),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSColor *)selectedSegmentBezelColor
{
    return objc_getAssociatedObject(self, &PearsSegmentBezelColorKey);
}
- (void)setSelectedSegmentBezelColor:(NSColor *)color
{
    objc_setAssociatedObject(self, &PearsSegmentBezelColorKey, color,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    [self setNeedsDisplay:YES];
}
- (long long)indexOfSelectedItem { return self.selectedSegment; }
- (double)doubleValueForSelectedSegment
{
    return self.selectedSegment < 0 ? 0.0 : (double)self.selectedSegment;
}
- (long long)selectedTag
{
    long long selected = self.selectedSegment;
    return selected < 0 ? 0 : [self tagForSegment:selected];
}

- (NSString *)labelForSegment:(long long)segment
{
    return PearsSegmentGet(self, segment, @"label") ?: @"";
}
- (void)setLabel:(NSString *)label forSegment:(long long)segment
{
    PearsSegmentSetCopied(self, segment, @"label", label);
}
- (NSImage *)imageForSegment:(long long)segment
{
    return PearsSegmentGet(self, segment, @"image");
}
- (void)setImage:(NSImage *)image forSegment:(long long)segment
{
    PearsSegmentSet(self, segment, @"image", image);
}
- (NSImage *)alternateImageForSegment:(long long)segment
{
    return PearsSegmentGet(self, segment, @"alternateImage");
}
- (void)setAlternateImage:(NSImage *)image forSegment:(long long)segment
{
    PearsSegmentSet(self, segment, @"alternateImage", image);
}
- (long long)alignmentForSegment:(long long)segment
{
    return [PearsSegmentGet(self, segment, @"alignment") longLongValue];
}
- (void)setAlignment:(long long)alignment forSegment:(long long)segment
{
    PearsSegmentSet(self, segment, @"alignment", @(alignment));
}
- (unsigned long long)imageScalingForSegment:(long long)segment
{
    return [PearsSegmentGet(self, segment, @"imageScaling") unsignedLongLongValue];
}
- (void)setImageScaling:(unsigned long long)scaling forSegment:(long long)segment
{
    PearsSegmentSet(self, segment, @"imageScaling", @(scaling));
}
- (signed char)showsMenuIndicatorForSegment:(long long)segment
{
    id value = PearsSegmentGet(self, segment, @"showsMenuIndicator");
    return value == nil ? 0 : [value boolValue];
}
- (void)setShowsMenuIndicator:(signed char)shows forSegment:(long long)segment
{
    PearsSegmentSet(self, segment, @"showsMenuIndicator", @(shows != 0));
}
- (void)setAccessibilityIdentifier:(NSString *)identifier
                       forSegment:(long long)segment
{
    PearsSegmentSetCopied(self, segment, @"accessibilityIdentifier", identifier);
}
- (void)setAccessibilityLabel:(NSString *)label forSegment:(long long)segment
{
    PearsSegmentSetCopied(self, segment, @"accessibilityLabel", label);
}
- (void)setAccessibilityUserInputLabels:(NSArray *)labels
                            forSegment:(long long)segment
{
    PearsSegmentSet(self, segment, @"accessibilityUserInputLabels",
                    labels == nil ? nil : [labels copy]);
}
- (signed char)isSelectedForSegment:(long long)segment
{
    return [PearsSegmentGet(self, segment, @"selected") boolValue];
}
- (void)setSelected:(signed char)selected forSegment:(long long)segment
{
    // Keep the per-segment flags and the control-level selected index in sync.
    // Cocoa exposes a single selected segment, even when callers use the
    // per-segment setter.
    if (segment < 0 || segment >= self.segmentCount)
        return;
    if (selected) {
        self.selectedSegment = segment;
    } else if (self.selectedSegment == segment) {
        self.selectedSegment = -1;
    } else {
        PearsSegmentSet(self, segment, @"selected", @NO);
    }
}
- (signed char)isEnabledForSegment:(long long)segment
{
    id enabled = PearsSegmentGet(self, segment, @"enabled");
    return enabled == nil ? 1 : [enabled boolValue];
}
- (void)setEnabled:(signed char)enabled forSegment:(long long)segment
{
    if (segment < 0 || segment >= self.segmentCount)
        return;
    BOOL isEnabled = enabled != 0;
    PearsSegmentSet(self, segment, @"enabled", @(isEnabled));
    if (!isEnabled && self.selectedSegment == segment)
        self.selectedSegment = -1;
}
- (long long)tagForSegment:(long long)segment
{
    id tag = PearsSegmentGet(self, segment, @"tag");
    return tag == nil ? 0 : [tag longLongValue];
}
- (void)setTag:(long long)tag forSegment:(long long)segment
{
    PearsSegmentSet(self, segment, @"tag", @(tag));
}
- (void)setWidth:(double)width forSegment:(long long)segment
{
    if (!isfinite(width) || width < 0.0)
        return;
    // Zero means natural sizing; do not retain a redundant explicit override.
    PearsSegmentSet(self, segment, @"width", width == 0.0 ? nil : @(width));
}
- (double)widthForSegment:(long long)segment
{
    id width = PearsSegmentGet(self, segment, @"width");
    return width == nil ? 0.0 : [width doubleValue];
}
- (void)setToolTip:(NSString *)tip forSegment:(long long)segment
{
    PearsSegmentSetCopied(self, segment, @"toolTip", tip);
}
- (NSString *)toolTipForSegment:(long long)segment
{
    return PearsSegmentGet(self, segment, @"toolTip");
}
- (void)setMenu:(NSMenu *)menu forSegment:(long long)segment
{
    PearsSegmentSet(self, segment, @"menu", menu);
}
- (NSMenu *)menuForSegment:(long long)segment
{
    return PearsSegmentGet(self, segment, @"menu");
}
- (signed char)selectSegmentWithTag:(long long)tag
{
    for (long long index = 0; index < self.segmentCount; ++index) {
        if ([self tagForSegment:index] == tag) {
            self.selectedSegment = index;
            return 1;
        }
    }
    return 0;
}
- (signed char)isBordered
{
    id value = objc_getAssociatedObject(self, &PearsSegmentBorderedKey);
    return value == nil ? 1 : [value boolValue];
}
- (void)setBordered:(signed char)value
{
    objc_setAssociatedObject(self, &PearsSegmentBorderedKey, @(value != 0),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

+ (instancetype)segmentedControlWithLabels:(NSArray *)labels
                              trackingMode:(unsigned long long)mode
                                    target:(id)target
                                    action:(SEL)action
{
    NSSegmentedControl *control = [[self alloc] initWithFrame:NSMakeRect(0, 0, 0, 0)];
    control.segmentCount = (long long)labels.count;
    control.trackingMode = mode;
    control.target = target;
    control.action = action;
    for (long long index = 0; index < control.segmentCount; ++index)
        [control setLabel:labels[(NSUInteger)index] forSegment:index];
    return control;
}

+ (instancetype)segmentedControlWithImages:(NSArray *)images
                              trackingMode:(unsigned long long)mode
                                    target:(id)target
                                    action:(SEL)action
{
    NSSegmentedControl *control = [[self alloc] initWithFrame:NSMakeRect(0, 0, 0, 0)];
    control.segmentCount = (long long)images.count;
    control.trackingMode = mode;
    control.target = target;
    control.action = action;
    for (long long index = 0; index < control.segmentCount; ++index)
        [control setImage:images[(NSUInteger)index] forSegment:index];
    return control;
}

@end
