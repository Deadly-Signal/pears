// SPDX-License-Identifier: MIT
#import <AppKit/NSSegmentedControl.h>
#import <AppKit/NSMenu.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSArray.h>
#import <AppKit/NSStringDrawing.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSAccessibilityElement.h>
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
static char PearsSegmentHighlightedIndexKey;
static char PearsSegmentKeyboardKey;
static char PearsSegmentMouseTrackingKey;
static char PearsSegmentTrackingInitialKey;

static long long PearsSegmentAtPoint(NSSegmentedControl *control, NSPoint point)
{
    NSRect bounds = control.bounds;
    if (point.x < NSMinX(bounds) || point.x >= NSMaxX(bounds) ||
        point.y < NSMinY(bounds) || point.y >= NSMaxY(bounds))
        return -1;
    long long count = control.segmentCount;
    if (count <= 0 || bounds.size.width <= 0.0)
        return -1;
    double x = point.x - NSMinX(bounds);
    double total = 0.0;
    for (long long index = 0; index < count; ++index) {
        double width = [control widthForSegment:index];
        if (width <= 0.0 || !isfinite(width))
            width = bounds.size.width / (double)count;
        if (x >= total && x < total + width)
            return index;
        total += width;
    }
    return -1;
}

static NSPoint PearsSegmentPointInView(NSSegmentedControl *control,
                                       NSEvent *event)
{
    NSPoint point = event.locationInWindow;
    if ([control respondsToSelector:@selector(convertPoint:fromView:)])
        point = [control convertPoint:point fromView:nil];
    return point;
}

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

- (long long)segmentCount { return (long long)[PearsSegments(self, NO) count]; }

- (void)drawRect:(NSRect)dirtyRect
{
    if ([NSGraphicsContext currentContext].CGContext == NULL)
        return;
    NSRect bounds = self.bounds;
    [[NSColor controlBackgroundColor] setFill];
    NSRectFill(NSIntersectionRect(bounds, dirtyRect));
    long long count = self.segmentCount;
    if (count <= 0 || bounds.size.width <= 0.0)
        return;

    id highlightValue = objc_getAssociatedObject(self,
                                                  &PearsSegmentHighlightedIndexKey);
    long long highlighted = highlightValue == nil ? -1
        : [highlightValue longLongValue];
    for (long long index = 0; index < count; ++index) {
        NSRect rect = [self rectForSegment:index];
        if (rect.size.width <= 0.0) continue;
        BOOL enabled = self.isEnabled && [self isEnabledForSegment:index];
        if (index == self.selectedSegment || index == highlighted) {
            NSColor *fill = !enabled ? [NSColor controlBackgroundColor] :
                (index == self.selectedSegment
                    ? (self.selectedSegmentBezelColor ?: [NSColor selectedControlColor])
                    : [NSColor selectedControlColor]);
            [fill setFill];
            NSRectFill(NSIntersectionRect(rect, dirtyRect));
        } else if (self.segmentStyle != 0) {
            [[NSColor controlBackgroundColor] setFill];
            NSRectFill(NSIntersectionRect(rect, dirtyRect));
        }
        NSString *label = [self labelForSegment:index];
        NSImage *image = index == highlighted && [self alternateImageForSegment:index]
            ? [self alternateImageForSegment:index] : [self imageForSegment:index];
        if (label.length != 0 || image != nil) {
            [enabled ? [NSColor controlTextColor] : [NSColor disabledControlTextColor] set];
            NSSize size = [label sizeWithAttributes:nil];
            NSSize imageSize = image == nil ? NSZeroSize : image.size;
            CGFloat gap = image != nil && label.length != 0 ? 4.0 : 0.0;
            CGFloat totalWidth = imageSize.width + gap + size.width;
            NSPoint origin = NSMakePoint(NSMinX(rect) + (rect.size.width - totalWidth) / 2.0,
                                         NSMinY(rect) + (rect.size.height - size.height) / 2.0);
            NSRect imageRect = NSMakeRect(origin.x, NSMidY(rect) - imageSize.height / 2.0,
                                          imageSize.width, imageSize.height);
            if (image != nil)
            [image drawInRect:imageRect fromRect:NSZeroRect
                   operation:NSCompositeSourceOver
                    fraction:enabled ? 1.0 : 0.45];
            if (label.length != 0)
                [label drawAtPoint:NSMakePoint(origin.x + imageSize.width + gap, origin.y)
                    withAttributes:nil];
        }
        if (self.isBordered) {
            [(self.segmentStyle == 0 ? [NSColor grayColor] :
              [NSColor controlTextColor]) setStroke];
            NSFrameRect(rect);
        }
    }
    if (self.window.firstResponder == self) {
        CGContextRef context = [NSGraphicsContext currentContext].CGContext;
        if (context != NULL) {
            [[NSColor selectedControlColor] setStroke];
            CGContextSetLineWidth(context, 2.0);
            CGContextStrokeRect(context, CGRectMake(NSMinX(bounds) + 1.0,
                NSMinY(bounds) + 1.0, fmax(0.0, bounds.size.width - 2.0),
                fmax(0.0, bounds.size.height - 2.0)));
        }
    }
}

- (void)mouseDown:(NSEvent *)event
{
    if (!self.isEnabled || event == nil || self.isHiddenOrHasHiddenAncestor)
        return;
    long long index = PearsSegmentAtPoint(self, PearsSegmentPointInView(self, event));
    if (index < 0 || ![self isEnabledForSegment:index])
        return;
    objc_setAssociatedObject(self, &PearsSegmentMouseTrackingKey, @YES,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsSegmentTrackingInitialKey, @(index),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsSegmentHighlightedIndexKey, @(index),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (void)mouseDragged:(NSEvent *)event
{
    if (![objc_getAssociatedObject(self, &PearsSegmentMouseTrackingKey) boolValue] ||
        event == nil)
        return;
    long long index = PearsSegmentAtPoint(self, PearsSegmentPointInView(self, event));
    if (index >= 0 && ![self isEnabledForSegment:index])
        index = -1;
    objc_setAssociatedObject(self, &PearsSegmentHighlightedIndexKey,
                             index < 0 ? nil : @(index),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (void)mouseUp:(NSEvent *)event
{
    if (![objc_getAssociatedObject(self, &PearsSegmentMouseTrackingKey) boolValue])
        return;
    long long index = event == nil ? -1
        : PearsSegmentAtPoint(self, PearsSegmentPointInView(self, event));
    objc_setAssociatedObject(self, &PearsSegmentHighlightedIndexKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsSegmentMouseTrackingKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsSegmentTrackingInitialKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
    if (self.isEnabled && index >= 0 && [self isEnabledForSegment:index]) {
        if (self.trackingMode == 0) {
            BOOL changed = self.selectedSegment != index;
            self.selectedSegment = index;
            if (changed && self.action != NULL)
                [self sendAction:self.action to:self.target];
        } else if (self.trackingMode == 1) {
            [self setSelected:![self isSelectedForSegment:index] forSegment:index];
            if (self.action != NULL)
                [self sendAction:self.action to:self.target];
        } else {
            [self sendAction:self.action to:self.target];
        }
    }
}

- (void)keyDown:(NSEvent *)event
{
    if (!self.isEnabled || event == nil || event.type != NSEventTypeKeyDown) {
        [super keyDown:event];
        return;
    }
    unsigned short key = event.keyCode;
    if (key == 123 || key == 124) {
        if (self.segmentCount <= 0)
            return;
        long long direction = key == 123 ? -1 : 1;
        long long index = self.selectedSegment;
        if (index < 0)
            index = direction > 0 ? -1 : self.segmentCount;
        for (long long offset = 0; offset < self.segmentCount; ++offset) {
            index = (index + direction + self.segmentCount) % self.segmentCount;
            if ([self isEnabledForSegment:index]) {
                BOOL changed = self.selectedSegment != index;
                self.selectedSegment = index;
                if (changed && self.action != NULL)
                    [self sendAction:self.action to:self.target];
                return;
            }
        }
        return;
    }
    if (key == 36 || key == 76 || key == 49) {
        long long index = self.selectedSegment;
        if (index < 0) {
            for (long long i = 0; i < self.segmentCount; ++i)
                if ([self isEnabledForSegment:i]) { index = i; break; }
        }
        if (index >= 0) {
            objc_setAssociatedObject(self, &PearsSegmentKeyboardKey, @(key),
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(self, &PearsSegmentHighlightedIndexKey, @(index),
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            [self setNeedsDisplay:YES];
        }
        return;
    }
    [super keyDown:event];
}

- (void)keyUp:(NSEvent *)event
{
    NSNumber *tracked = objc_getAssociatedObject(self, &PearsSegmentKeyboardKey);
    if (tracked == nil || event.type != NSEventTypeKeyUp ||
        tracked.unsignedShortValue != event.keyCode) {
        [super keyUp:event];
        return;
    }
    NSNumber *segment = objc_getAssociatedObject(self, &PearsSegmentHighlightedIndexKey);
    objc_setAssociatedObject(self, &PearsSegmentKeyboardKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsSegmentHighlightedIndexKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
    if (self.isEnabled && segment != nil) {
        self.selectedSegment = segment.longLongValue;
        [self sendAction:self.action to:self.target];
    }
}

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

- (NSRect)rectForSegment:(long long)segment
{
    NSRect bounds = self.bounds;
    if (segment < 0 || segment >= self.segmentCount || bounds.size.width <= 0.0)
        return NSZeroRect;
    CGFloat equalWidth = bounds.size.width / (CGFloat)self.segmentCount;
    CGFloat x = NSMinX(bounds);
    for (long long index = 0; index < segment; ++index) {
        CGFloat width = [self widthForSegment:index];
        x += width > 0.0 ? width : equalWidth;
    }
    CGFloat width = [self widthForSegment:segment];
    if (width <= 0.0) width = equalWidth;
    return NSMakeRect(x, NSMinY(bounds), fmin(width, NSMaxX(bounds) - x),
                      bounds.size.height);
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

- (BOOL)acceptsFirstResponder { return self.isEnabled; }
- (NSString *)accessibilityLabel { return @"Segmented control"; }
- (id)accessibilityValue
{
    long long selected = self.selectedSegment;
    return selected < 0 ? @"" : [self labelForSegment:selected];
}
- (id)accessibilityRole { return self.segmentStyle == 5 ? @"AXTabGroup" : @"AXRadioGroup"; }
- (id)accessibilityRoleAttribute { return [self accessibilityRole]; }
- (id)accessibilityValueAttribute { return [self accessibilityValue]; }
- (id)accessibilityHelp { return @"Selects one of the available segments."; }
- (id)accessibilityHelpAttribute { return [self accessibilityHelp]; }
- (signed char)isAccessibilityEnabled { return self.isEnabled; }
- (signed char)accessibilityEnabledAttribute { return self.isEnabled; }
- (signed char)isAccessibilityFocused { return self.window != nil &&
    self.window.firstResponder == self; }
- (signed char)accessibilityFocusedAttribute { return [self isAccessibilityFocused]; }
- (NSArray *)accessibilityChildrenAttribute
{
    NSMutableArray *children = [NSMutableArray arrayWithCapacity:(NSUInteger)self.segmentCount];
    NSAccessibilityRole childRole = self.segmentStyle == 5
        ? @"AXTab" : NSAccessibilityRadioButtonRole;
    for (long long index = 0; index < self.segmentCount; index++) {
        NSAccessibilityElement *child = [NSAccessibilityElement
            accessibilityElementWithRole:childRole frame:[self rectForSegment:index]
            label:[self labelForSegment:index] parent:self];
        child.accessibilitySelected = [self isSelectedForSegment:index];
        child.accessibilityElement = [self isEnabledForSegment:index];
        [children addObject:child];
    }
    return children;
}
- (NSArray *)accessibilityChildrenInNavigationOrderAttribute
{ return [self accessibilityChildrenAttribute]; }
- (NSArray *)accessibilitySelectedChildrenAttribute
{
    NSMutableArray *selected = [NSMutableArray array];
    for (id child in [self accessibilityChildrenAttribute])
        if ([child isAccessibilitySelected]) [selected addObject:child];
    return selected;
}
- (NSArray *)accessibilityActionNames
{ return @[@"AXIncrement", @"AXDecrement", @"AXPress"]; }
- (BOOL)accessibilityPerformAction:(NSString *)action
{
    if ([action isEqualToString:@"AXIncrement"])
        return [self accessibilityPerformIncrement];
    if ([action isEqualToString:@"AXDecrement"])
        return [self accessibilityPerformDecrement];
    return [action isEqualToString:@"AXPress"] ? [self accessibilityPerformPress] : NO;
}
- (BOOL)accessibilityPerformIncrement
{
    if (!self.isEnabled || self.segmentCount <= 0) return NO;
    long long old = self.selectedSegment;
    for (long long index = old + 1; index < self.segmentCount; ++index) {
        if ([self isEnabledForSegment:index]) {
            self.selectedSegment = index;
            if (old != index && self.action != NULL)
                [self sendAction:self.action to:self.target];
            return old != index;
        }
    }
    return NO;
}
- (BOOL)accessibilityPerformDecrement
{
    if (!self.isEnabled || self.segmentCount <= 0) return NO;
    long long old = self.selectedSegment;
    for (long long index = old < 0 ? self.segmentCount - 1 : old - 1;
         index >= 0; --index) {
        if ([self isEnabledForSegment:index]) {
            self.selectedSegment = index;
            if (old != index && self.action != NULL)
                [self sendAction:self.action to:self.target];
            return old != index;
        }
    }
    return NO;
}
- (BOOL)accessibilityPerformPress
{
    long long selected = self.selectedSegment;
    if (!self.isEnabled || selected < 0 || ![self isEnabledForSegment:selected])
        return NO;
    [self sendAction:self.action to:self.target];
    return YES;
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
