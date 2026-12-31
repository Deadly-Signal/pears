// SPDX-License-Identifier: MIT
#import <AppKit/NSButton.h>
#import <AppKit/NSButtonCell.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSAccessibility.h>
#import <AppKit/NSView.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSSound.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSAttributedString.h>
#import <CoreText/CTFont.h>
#import <CoreText/CTLine.h>
#import <CoreText/CTStringAttributes.h>
#import <CoreGraphics/CGContext.h>
#import <objc/runtime.h>
#import <math.h>

@interface NSButtonCell (PearsButtonStateMasks)
- (void)setShowsStateBy:(NSUInteger)value;
- (void)setHighlightsBy:(NSUInteger)value;
@end
@interface NSButton (PearsButtonStateMasks)
- (NSUInteger)showsStateBy;
- (NSUInteger)highlightsBy;
@end

static char PearsButtonTitleKey;
static char PearsButtonAlternateTitleKey;
static char PearsButtonAttributedTitleKey;
static char PearsButtonAttributedAlternateTitleKey;
static char PearsButtonStateKey;
static char PearsButtonTypeKey;
static char PearsButtonBorderedKey;
static char PearsButtonTransparentKey;
static char PearsButtonImageKey;
static char PearsButtonAlternateImageKey;
static char PearsButtonSoundKey;
static char PearsButtonImagePositionKey;
static char PearsButtonImageScalingKey;
static char PearsButtonBezelStyleKey;
static char PearsButtonTrackingKey;
static char PearsButtonPressedInsideKey;
static char PearsButtonKeyboardTrackingKey;
static char PearsButtonAllowsMixedStateKey;
static char PearsButtonPeriodicDelayKey;
static char PearsButtonPeriodicIntervalKey;
static char PearsButtonKeyEquivalentKey;
static char PearsButtonKeyEquivalentModifierMaskKey;
static char PearsButtonShowsBorderOnlyWhileInsideKey;
static char PearsButtonHighlightedKey;
static char PearsButtonAlwaysEnablesRadioExclusivityKey;
static char PearsButtonControlSizeKey;
static char PearsButtonShowsStateByKey;
static char PearsButtonHighlightsByKey;
static char PearsButtonContentTintColorKey;
static char PearsButtonImageHugsTitleKey;

static NSButtonCell *PearsButtonCell(NSButton *button)
{
    id cell = button.cell;
    return [cell isKindOfClass:[NSButtonCell class]] ? cell : nil;
}

static BOOL PearsButtonPointerIsInside(NSButton *button, NSEvent *event)
{
    NSPoint local = [button convertPoint:event.locationInWindow fromView:nil];
    return NSPointInRect(local, button.bounds);
}

static void PearsButtonUpdateTracking(NSButton *button, BOOL active, BOOL inside)
{
    BOOL oldActive = [objc_getAssociatedObject(button, &PearsButtonTrackingKey) boolValue];
    BOOL oldInside = [objc_getAssociatedObject(button, &PearsButtonPressedInsideKey) boolValue];
    if (active)
        objc_setAssociatedObject(button, &PearsButtonTrackingKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    else
        objc_setAssociatedObject(button, &PearsButtonTrackingKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (inside)
        objc_setAssociatedObject(button, &PearsButtonPressedInsideKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    else
        objc_setAssociatedObject(button, &PearsButtonPressedInsideKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (oldActive != active || oldInside != inside)
        [button setNeedsDisplay:YES];
}

static BOOL PearsButtonKnownBezelStyle(NSBezelStyle style)
{
    switch (style) {
        case NSBezelStyleAutomatic:
        case NSRoundedBezelStyle:
        case NSRegularSquareBezelStyle:
        case NSThickSquareBezelStyle:
        case NSThickerSquareBezelStyle:
        case NSDisclosureBezelStyle:
        case NSShadowlessSquareBezelStyle:
        case NSCircularBezelStyle:
        case NSTexturedSquareBezelStyle:
        case NSHelpButtonBezelStyle:
        case NSSmallSquareBezelStyle:
        case NSTexturedRoundedBezelStyle:
        case NSRoundRectBezelStyle:
        case NSRecessedBezelStyle:
        case NSRoundedDisclosureBezelStyle:
        case NSInlineBezelStyle:
            return YES;
        default:
            return NO;
    }
}

static void PearsButtonAddRoundedPath(CGContextRef context, NSRect rect, double radius)
{
    double r = fmin(radius, fmin(rect.size.width, rect.size.height) / 2.0);
    double minX = rect.origin.x;
    double maxX = NSMaxX(rect);
    double minY = rect.origin.y;
    double maxY = NSMaxY(rect);
    CGContextBeginPath(context);
    CGContextMoveToPoint(context, minX + r, minY);
    CGContextAddLineToPoint(context, maxX - r, minY);
    CGContextAddArcToPoint(context, maxX, minY, maxX, minY + r, r);
    CGContextAddLineToPoint(context, maxX, maxY - r);
    CGContextAddArcToPoint(context, maxX, maxY, maxX - r, maxY, r);
    CGContextAddLineToPoint(context, minX + r, maxY);
    CGContextAddArcToPoint(context, minX, maxY, minX, maxY - r, r);
    CGContextAddLineToPoint(context, minX, minY + r);
    CGContextAddArcToPoint(context, minX, minY, minX + r, minY, r);
    CGContextClosePath(context);
}

static void PearsButtonFillRoundedRect(CGContextRef context, NSRect rect,
                                       double radius, NSColor *color)
{
    [color setFill];
    PearsButtonAddRoundedPath(context, rect, radius);
    CGContextFillPath(context);
}

static void PearsButtonStrokeRoundedRect(CGContextRef context, NSRect rect,
                                         double radius, CGFloat gray, CGFloat width)
{
    CGContextSetRGBStrokeColor(context, gray, gray, gray, 1.0);
    CGContextSetLineWidth(context, width);
    PearsButtonAddRoundedPath(context, rect, radius);
    CGContextStrokePath(context);
}

static void PearsButtonDrawBezel(NSButton *button, CGContextRef context, NSRect bounds)
{
    typedef struct {
        BOOL rounded;
        BOOL circular;
        BOOL recessed;
        BOOL textured;
        CGFloat radius;
        CGFloat borderWidth;
        CGFloat horizontalInset;
        CGFloat verticalInset;
    } PearsBezelMetrics;

    NSBezelStyle style = button.bezelStyle;
    if (style == NSBezelStyleAutomatic || style == NSBezelStylePush ||
        style == NSBezelStyleFlexiblePush)
        style = NSRoundedBezelStyle;
    // Tahoe's three public control sizes map to regular/small/mini metrics.
    // Keep each dimension explicit so styles do not inherit accidental scaling.
    static const PearsBezelMetrics sizeMetrics[] = {
        { NO, NO, NO, NO, 7.0, 1.0, 5.0, 3.0 },
        { NO, NO, NO, NO, 6.0, 1.0, 4.0, 2.5 },
        { NO, NO, NO, NO, 5.0, 1.0, 3.0, 2.0 }
    };
    NSUInteger sizeIndex = button.controlSize < 3 ? button.controlSize : 0;
    PearsBezelMetrics metrics = sizeMetrics[sizeIndex];
    metrics.rounded = NO;
    metrics.circular = NO;
    metrics.recessed = NO;
    metrics.textured = NO;
    switch (style) {
        case NSRoundedBezelStyle:
        case NSRoundedDisclosureBezelStyle:
            metrics.rounded = YES;
            metrics.radius = sizeMetrics[sizeIndex].radius;
            break;
        case NSRoundRectBezelStyle:
        case NSTexturedRoundedBezelStyle:
            metrics.rounded = YES;
            metrics.radius = 3.0;
            break;
        case NSCircularBezelStyle:
        case NSHelpButtonBezelStyle:
            metrics.circular = YES;
            break;
        case NSThickSquareBezelStyle:
            metrics.borderWidth = 1.5;
            break;
        case NSThickerSquareBezelStyle:
            metrics.borderWidth = 2.0;
            break;
        case NSRecessedBezelStyle:
            metrics.recessed = YES;
            metrics.borderWidth = 1.5;
            break;
        case NSTexturedSquareBezelStyle:
            metrics.textured = YES;
            break;
        default:
            break;
    }
    metrics.textured = metrics.textured || style == NSTexturedRoundedBezelStyle ||
        style == NSBezelStyleToolbar;
    BOOL pointerInside =
        [objc_getAssociatedObject(button, &PearsButtonPressedInsideKey) boolValue];
    if (!button.isBordered || button.isTransparent ||
        (button.showsBorderOnlyWhileMouseInside && !pointerInside) ||
        bounds.size.width <= 0.0 || bounds.size.height <= 0.0)
        return;

    NSRect bezel = NSInsetRect(bounds, metrics.horizontalInset * 0.2,
                               metrics.verticalInset * 0.25);
    BOOL pressed = (pointerInside && button.highlightsBy != 0 &&
        [objc_getAssociatedObject(button, &PearsButtonTrackingKey) boolValue]) ||
        (button.highlightsBy != 0 &&
         [objc_getAssociatedObject(button, &PearsButtonHighlightedKey) boolValue]) ||
        objc_getAssociatedObject(button, &PearsButtonKeyboardTrackingKey) != nil;
    NSColor *fill = [NSColor controlBackgroundColor];
    if (!button.isEnabled)
        fill = [NSColor colorWithCalibratedWhite:0.90 alpha:1.0];
    else if (pressed || (button.showsStateBy != 0 && button.state != 0))
        fill = [NSColor selectedControlColor];
    if (metrics.circular) {
        if (button.state == 0 && !pressed && metrics.recessed)
            fill = [NSColor colorWithCalibratedWhite:0.80 alpha:1.0];
        [fill setFill];
        CGContextFillEllipseInRect(context, bezel);
        CGContextSetRGBStrokeColor(context, 0.32, 0.32, 0.34, 1.0);
        CGContextSetLineWidth(context, metrics.borderWidth);
        CGContextStrokeEllipseInRect(context, bezel);
        return;
    }

    BOOL inlineStyle = style == NSInlineBezelStyle;
    if (metrics.recessed && button.state == 0 && !pressed)
        fill = [NSColor colorWithCalibratedWhite:0.80 alpha:1.0];
    if (metrics.textured && button.state == 0 && !pressed)
        fill = [NSColor colorWithCalibratedWhite:0.86 alpha:1.0];

    if (metrics.rounded) {
        PearsButtonFillRoundedRect(context, bezel,
            fmin(metrics.radius, bezel.size.height / 2.0), fill);
        if (metrics.textured) {
            CGContextSaveGState(context);
            PearsButtonAddRoundedPath(context, bezel,
                fmin(metrics.radius, bezel.size.height / 2.0));
            CGContextClip(context);
            for (double y = bezel.origin.y + 2.0; y < NSMaxY(bezel); y += 4.0) {
                CGContextSetRGBFillColor(context, 1.0, 1.0, 1.0, 0.20);
                CGContextFillRect(context, CGRectMake(bezel.origin.x, y,
                    bezel.size.width, 1.0));
            }
            CGContextRestoreGState(context);
        }
        PearsButtonStrokeRoundedRect(context, bezel, metrics.radius,
            metrics.recessed ? 0.28 : 0.38, metrics.borderWidth);
    } else if (inlineStyle) {
        [[NSColor controlBackgroundColor] setFill];
        NSRectFill(bounds);
        CGContextSetRGBStrokeColor(context, 0.40, 0.40, 0.42, 1.0);
        CGContextSetLineWidth(context, 1.0);
        CGContextMoveToPoint(context, bezel.origin.x, bezel.origin.y + 0.5);
        CGContextAddLineToPoint(context, NSMaxX(bezel), bezel.origin.y + 0.5);
        CGContextStrokePath(context);
    } else {
        [fill setFill];
        CGContextFillRect(context, bezel);
        if (metrics.textured) {
            for (double x = bezel.origin.x + 2.0; x < NSMaxX(bezel); x += 4.0) {
                CGContextSetRGBFillColor(context, 1.0, 1.0, 1.0, 0.16);
                CGContextFillRect(context, CGRectMake(x, bezel.origin.y, 1.0,
                                                       bezel.size.height));
            }
        }
        CGContextSetRGBStrokeColor(context, metrics.recessed ? 0.28 : 0.38,
                                   metrics.recessed ? 0.28 : 0.38,
                                   metrics.recessed ? 0.30 : 0.40, 1.0);
        CGContextSetLineWidth(context, metrics.borderWidth);
        CGContextStrokeRect(context, bezel);
    }
}

@implementation NSButton

+ (instancetype)buttonWithTitle:(NSString *)title target:(id)target action:(SEL)action
{
    NSButton *button = [[self alloc] initWithFrame:NSZeroRect];
    button.title = title ?: @"";
    button.target = target;
    button.action = action;
    return button;
}

+ (instancetype)buttonWithImage:(NSImage *)image target:(id)target action:(SEL)action
{
    NSButton *button = [[self alloc] initWithFrame:NSZeroRect];
    button.image = image;
    button.target = target;
    button.action = action;
    return button;
}

+ (instancetype)buttonWithTitle:(NSString *)title image:(NSImage *)image
                         target:(id)target action:(SEL)action
{
    NSButton *button = [self buttonWithTitle:title target:target action:action];
    button.image = image;
    return button;
}

+ (instancetype)checkboxWithTitle:(NSString *)title target:(id)target action:(SEL)action
{
    NSButton *button = [self buttonWithTitle:title target:target action:action];
    button.buttonType = NSButtonTypeSwitch;
    button.bordered = NO;
    return button;
}

+ (instancetype)radioButtonWithTitle:(NSString *)title target:(id)target action:(SEL)action
{
    NSButton *button = [self buttonWithTitle:title target:target action:action];
    button.buttonType = NSButtonTypeRadio;
    button.bordered = NO;
    return button;
}

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        [self setCell:[[NSButtonCell alloc] initTextCell:@""]];
        self.title = @"";
        self.state = 0;
        self.bordered = YES;
        self.imagePosition = NSImageLeft;
    }
    return self;
}

- (NSString *)title
{
    return objc_getAssociatedObject(self, &PearsButtonTitleKey) ?: @"";
}

- (void)setTitle:(NSString *)title
{
    objc_setAssociatedObject(self, &PearsButtonTitleKey, title,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    objc_setAssociatedObject(self, &PearsButtonAttributedTitleKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [PearsButtonCell(self) setTitle:title ?: @""];
    [self setNeedsDisplay:YES];
    [self invalidateIntrinsicContentSize];
}

- (NSString *)alternateTitle
{
    return objc_getAssociatedObject(self, &PearsButtonAlternateTitleKey) ?: @"";
}

- (void)setAlternateTitle:(NSString *)title
{
    objc_setAssociatedObject(self, &PearsButtonAlternateTitleKey, title,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    objc_setAssociatedObject(self, &PearsButtonAttributedAlternateTitleKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [PearsButtonCell(self) setAlternateTitle:title ?: @""];
    [self setNeedsDisplay:YES];
    [self invalidateIntrinsicContentSize];
}

- (NSAttributedString *)attributedTitle
{
    NSAttributedString *value =
        objc_getAssociatedObject(self, &PearsButtonAttributedTitleKey);
    return value ?: [[NSAttributedString alloc] initWithString:self.title];
}

- (void)setAttributedTitle:(NSAttributedString *)title
{
    NSAttributedString *copy = [title copy];
    objc_setAssociatedObject(self, &PearsButtonAttributedTitleKey, copy,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsButtonTitleKey, copy.string,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    [PearsButtonCell(self) setAttributedStringValue:copy];
    [self setNeedsDisplay:YES];
    [self invalidateIntrinsicContentSize];
}

- (NSAttributedString *)attributedAlternateTitle
{
    NSAttributedString *value =
        objc_getAssociatedObject(self, &PearsButtonAttributedAlternateTitleKey);
    return value ?: [[NSAttributedString alloc] initWithString:self.alternateTitle];
}

- (void)setAttributedAlternateTitle:(NSAttributedString *)title
{
    NSAttributedString *copy = [title copy];
    objc_setAssociatedObject(self, &PearsButtonAttributedAlternateTitleKey, copy,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsButtonAlternateTitleKey, copy.string,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    [PearsButtonCell(self) setAttributedAlternateTitle:copy];
    [self setNeedsDisplay:YES];
    [self invalidateIntrinsicContentSize];
}

- (NSInteger)state
{
    NSButtonCell *cell = PearsButtonCell(self);
    if (cell != nil)
        return cell.state;
    return [objc_getAssociatedObject(self, &PearsButtonStateKey) integerValue];
}

- (void)setState:(NSInteger)state
{
    if (state < -1)
        state = -1;
    if (state > 1)
        state = 1;
    if (state == -1 &&
        ![objc_getAssociatedObject(self, &PearsButtonAllowsMixedStateKey) boolValue])
        state = 0;
    if (self.state == state)
        return;
    objc_setAssociatedObject(self, &PearsButtonStateKey, @(state),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [PearsButtonCell(self) setState:state];
    [self setNeedsDisplay:YES];
}

- (void)setEnabled:(BOOL)enabled
{
    [super setEnabled:enabled];
    id cell = self.cell;
    if ([cell respondsToSelector:@selector(setEnabled:)])
        [cell setEnabled:enabled];
    if (!enabled) {
        objc_setAssociatedObject(self, &PearsButtonKeyboardTrackingKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        PearsButtonUpdateTracking(self, NO, NO);
        [self setNeedsDisplay:YES];
    }
}

- (NSButtonType)buttonType
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsButtonTypeKey);
    return value == nil ? NSButtonTypeMomentaryPushIn : value.unsignedIntegerValue;
}

- (void)setButtonType:(NSButtonType)type
{
    if (type > NSButtonTypeMultiLevelAccelerator)
        type = NSButtonTypeMomentaryPushIn;
    if (self.buttonType == type)
        return;
    objc_setAssociatedObject(self, &PearsButtonTypeKey, @(type),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [PearsButtonCell(self) setButtonType:type];
    if (type == NSButtonTypeSwitch || type == NSButtonTypeRadio)
        self.allowsMixedState = NO;
    if (type == NSButtonTypeSwitch && self.bezelStyle == NSBezelStyleAutomatic)
        self.bordered = NO;
    if (type == NSButtonTypeRadio || type == NSButtonTypeSwitch)
        self.imagePosition = NSNoImage;
    [self setHighlightsBy:(type == NSButtonTypeMomentaryPushIn ||
                           type == NSButtonTypeMomentaryLight) ? 1 : 0];
    [self setShowsStateBy:(type == NSButtonTypePushOnPushOff ||
                           type == NSButtonTypeToggle ||
                           type == NSButtonTypeOnOff ||
                           type == NSButtonTypeSwitch ||
                           type == NSButtonTypeRadio) ? 1 : 0];
    [self setNeedsDisplay:YES];
    [self invalidateIntrinsicContentSize];
}

- (void)performClick:(id)sender
{
    if (!self.isEnabled || self.isHiddenOrHasHiddenAncestor)
        return;
    BOOL momentaryState = self.buttonType == NSButtonTypeMomentaryChange ||
        self.buttonType == NSButtonTypeMomentaryLight;
    if (momentaryState)
        self.state = 1;
    switch (self.buttonType) {
        case NSButtonTypePushOnPushOff:
        case NSButtonTypeToggle:
        case NSButtonTypeOnOff:
        case NSButtonTypeSwitch:
            [self setNextState];
            break;
        case NSButtonTypeRadio:
            self.state = 1;
            for (NSView *sibling in self.superview.subviews) {
                if (![sibling isKindOfClass:[NSButton class]] || sibling == self)
                    continue;
                NSButton *peer = (NSButton *)sibling;
                BOOL sameActionGroup = self.action != NULL &&
                    peer.action == self.action;
                if (peer.buttonType == NSButtonTypeRadio &&
                    (self.alwaysEnablesRadioButtonExclusivity || sameActionGroup))
                    peer.state = 0;
            }
            break;
        default:
            break;
    }
    NSSound *sound = self.sound;
    if (sound != nil)
        (void)[sound play];
    [super performClick:sender];
    if (momentaryState)
        self.state = 0;
}

- (BOOL)alwaysEnablesRadioButtonExclusivity
{
    return [objc_getAssociatedObject(self, &PearsButtonAlwaysEnablesRadioExclusivityKey)
        boolValue];
}

- (void)setAlwaysEnablesRadioButtonExclusivity:(BOOL)enabled
{
    objc_setAssociatedObject(self, &PearsButtonAlwaysEnablesRadioExclusivityKey,
                             @(enabled), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (BOOL)allowsMixedState
{
    return [objc_getAssociatedObject(self, &PearsButtonAllowsMixedStateKey) boolValue];
}

- (void)setAllowsMixedState:(BOOL)allowsMixedState
{
    objc_setAssociatedObject(self, &PearsButtonAllowsMixedStateKey, @(allowsMixedState),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [PearsButtonCell(self) setAllowsMixedState:allowsMixedState];
    if (!allowsMixedState && self.state == -1)
        self.state = 0;
}

- (void)setNextState
{
    if (self.buttonType == NSButtonTypeMomentaryChange ||
        self.buttonType == NSButtonTypeMomentaryLight ||
        self.buttonType == NSButtonTypeMomentaryPushIn)
        return;
    if (self.allowsMixedState && self.buttonType != NSButtonTypeSwitch &&
        self.buttonType != NSButtonTypeRadio)
        self.state = self.state == 0 ? 1 : self.state == 1 ? -1 : 0;
    else
        self.state = self.state == 0 ? 1 : 0;
}

- (NSUInteger)showsStateBy
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsButtonShowsStateByKey);
    return value == nil ? 1 : value.unsignedIntegerValue;
}

- (void)setShowsStateBy:(NSUInteger)value
{
    objc_setAssociatedObject(self, &PearsButtonShowsStateByKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [PearsButtonCell(self) setShowsStateBy:value];
    [self setNeedsDisplay:YES];
}

- (NSUInteger)highlightsBy
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsButtonHighlightsByKey);
    return value == nil ? 1 : value.unsignedIntegerValue;
}

- (void)setHighlightsBy:(NSUInteger)value
{
    objc_setAssociatedObject(self, &PearsButtonHighlightsByKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [PearsButtonCell(self) setHighlightsBy:value];
    [self setNeedsDisplay:YES];
}

- (NSColor *)contentTintColor
{
    return objc_getAssociatedObject(self, &PearsButtonContentTintColorKey);
}

- (void)setContentTintColor:(NSColor *)color
{
    objc_setAssociatedObject(self, &PearsButtonContentTintColorKey, color,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (BOOL)imageHugsTitle
{
    return [objc_getAssociatedObject(self, &PearsButtonImageHugsTitleKey) boolValue];
}

- (void)setImageHugsTitle:(BOOL)value
{
    objc_setAssociatedObject(self, &PearsButtonImageHugsTitleKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (double)periodicDelay
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsButtonPeriodicDelayKey);
    return value == nil ? 0.5 : value.doubleValue;
}

- (void)setPeriodicDelay:(double)delay
{
    [self setPeriodicDelay:(float)delay interval:(float)self.periodicInterval];
}

- (double)periodicInterval
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsButtonPeriodicIntervalKey);
    return value == nil ? 0.075 : value.doubleValue;
}

- (void)setPeriodicInterval:(double)interval
{
    [self setPeriodicDelay:(float)self.periodicDelay interval:(float)interval];
}

- (void)getPeriodicDelay:(float *)delay interval:(float *)interval
{
    if (delay != NULL)
        *delay = (float)self.periodicDelay;
    if (interval != NULL)
        *interval = (float)self.periodicInterval;
}

- (void)setPeriodicDelay:(float)delay interval:(float)interval
{
    if (!isfinite(delay) || delay < 0.0f)
        delay = 0.0f;
    if (!isfinite(interval) || interval < 0.0f)
        interval = 0.0f;
    objc_setAssociatedObject(self, &PearsButtonPeriodicDelayKey, @(delay),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsButtonPeriodicIntervalKey, @(interval),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [PearsButtonCell(self) setPeriodicDelay:delay interval:interval];
}

- (BOOL)isBordered
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsButtonBorderedKey);
    return value == nil || value.boolValue;
}

- (void)setBordered:(BOOL)bordered
{
    objc_setAssociatedObject(self, &PearsButtonBorderedKey, @(bordered),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [PearsButtonCell(self) setBordered:bordered];
    [self setNeedsDisplay:YES];
    [self invalidateIntrinsicContentSize];
}

- (BOOL)isTransparent
{
    return [objc_getAssociatedObject(self, &PearsButtonTransparentKey) boolValue];
}

- (void)setTransparent:(BOOL)transparent
{
    objc_setAssociatedObject(self, &PearsButtonTransparentKey, @(transparent),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [PearsButtonCell(self) setTransparent:transparent];
    [self setNeedsDisplay:YES];
}

- (BOOL)showsBorderOnlyWhileMouseInside
{
    return [objc_getAssociatedObject(self, &PearsButtonShowsBorderOnlyWhileInsideKey)
        boolValue];
}

- (void)setShowsBorderOnlyWhileMouseInside:(BOOL)showsBorderOnlyWhileMouseInside
{
    objc_setAssociatedObject(self, &PearsButtonShowsBorderOnlyWhileInsideKey,
                             @(showsBorderOnlyWhileMouseInside),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [PearsButtonCell(self)
        setShowsBorderOnlyWhileMouseInside:showsBorderOnlyWhileMouseInside];
    [self setNeedsDisplay:YES];
}

- (void)highlight:(BOOL)highlight
{
    BOOL oldHighlight =
        [objc_getAssociatedObject(self, &PearsButtonHighlightedKey) boolValue];
    if (oldHighlight == highlight)
        return;
    objc_setAssociatedObject(self, &PearsButtonHighlightedKey,
                             highlight ? @YES : nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (NSImage *)image
{
    return objc_getAssociatedObject(self, &PearsButtonImageKey);
}

- (void)setImage:(NSImage *)image
{
    if (self.image == image)
        return;
    objc_setAssociatedObject(self, &PearsButtonImageKey, image,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [PearsButtonCell(self) setImage:image];
    [self setNeedsDisplay:YES];
    [self invalidateIntrinsicContentSize];
}

- (NSImage *)alternateImage
{
    return objc_getAssociatedObject(self, &PearsButtonAlternateImageKey);
}

- (void)setAlternateImage:(NSImage *)image
{
    objc_setAssociatedObject(self, &PearsButtonAlternateImageKey, image,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [PearsButtonCell(self) setAlternateImage:image];
    [self setNeedsDisplay:YES];
    [self invalidateIntrinsicContentSize];
}

- (NSSound *)sound
{
    return objc_getAssociatedObject(self, &PearsButtonSoundKey);
}

- (void)setSound:(NSSound *)sound
{
    objc_setAssociatedObject(self, &PearsButtonSoundKey, sound,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [PearsButtonCell(self) setSound:sound];
}

- (NSCellImagePosition)imagePosition
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsButtonImagePositionKey);
    return value == nil ? NSImageLeft : (NSCellImagePosition)value.unsignedIntegerValue;
}

- (NSImageScaling)imageScaling
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsButtonImageScalingKey);
    return value == nil ? NSImageScaleProportionallyDown :
        (NSImageScaling)value.unsignedIntegerValue;
}

- (void)setImageScaling:(NSImageScaling)scaling
{
    if (scaling > NSImageScaleProportionallyUpOrDown)
        scaling = NSImageScaleProportionallyDown;
    if (self.imageScaling == scaling)
        return;
    objc_setAssociatedObject(self, &PearsButtonImageScalingKey, @(scaling),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [PearsButtonCell(self) setImageScaling:scaling];
    [self setNeedsDisplay:YES];
}

- (NSBezelStyle)bezelStyle
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsButtonBezelStyleKey);
    return value == nil ? NSBezelStyleAutomatic : value.unsignedLongLongValue;
}

- (void)setBezelStyle:(NSBezelStyle)style
{
    if (!PearsButtonKnownBezelStyle(style))
        style = NSBezelStyleAutomatic;
    objc_setAssociatedObject(self, &PearsButtonBezelStyleKey, @(style),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [PearsButtonCell(self) setBezelStyle:style];
    [self setNeedsDisplay:YES];
    [self invalidateIntrinsicContentSize];
}

- (NSSize)intrinsicContentSize
{
    NSSize size = [super intrinsicContentSize];
    NSUInteger controlSize = self.controlSize;
    double standardHeight = controlSize == 2 ? 16.0 : controlSize == 1 ? 19.0 : 22.0;
    double titleWidth = self.title.length *
        (controlSize == 2 ? 5.5 : controlSize == 1 ? 6.5 : 7.0);
    NSImage *image = self.image;
    double imageWidth = image.isValid ? image.size.width : 0.0;
    double imageHeight = image.isValid ? image.size.height : 0.0;
    switch (self.imagePosition) {
        case NSImageOnly:
            size.width = imageWidth;
            size.height = imageHeight;
            break;
        case NSImageLeft:
        case NSImageRight:
        case NSImageLeading:
        case NSImageTrailing:
            size.width = titleWidth + (imageWidth > 0.0 ? imageWidth + 5.0 : 0.0);
            size.height = fmax(standardHeight, imageHeight);
            break;
        case NSImageAbove:
        case NSImageBelow:
            size.width = fmax(titleWidth, imageWidth);
            size.height = standardHeight + (imageHeight > 0.0 ? imageHeight + 4.0 : 0.0);
            break;
        default:
            size.width = fmax(titleWidth, imageWidth);
            size.height = fmax(standardHeight, imageHeight);
            break;
    }
    size.width += self.isBordered ? 14.0 : 4.0;
    size.height += self.isBordered ? 8.0 : 4.0;
    return size;
}

- (NSUInteger)controlSize
{
    NSNumber *size = objc_getAssociatedObject(self, &PearsButtonControlSizeKey);
    return size == nil ? 0 : size.unsignedIntegerValue;
}

- (void)setControlSize:(NSUInteger)size
{
    if (size > 2)
        size = 0;
    if (self.controlSize == size)
        return;
    objc_setAssociatedObject(self, &PearsButtonControlSizeKey, @(size),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [PearsButtonCell(self) setControlSize:size];
    [self invalidateIntrinsicContentSize];
    [self setNeedsDisplay:YES];
}

- (void)setImagePosition:(NSCellImagePosition)position
{
    if (position > NSImageTrailing)
        return;
    if (self.imagePosition == position)
        return;
    objc_setAssociatedObject(self, &PearsButtonImagePositionKey, @(position),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [PearsButtonCell(self) setImagePosition:position];
    [self setNeedsDisplay:YES];
    [self invalidateIntrinsicContentSize];
}

- (NSString *)keyEquivalent
{
    return objc_getAssociatedObject(self, &PearsButtonKeyEquivalentKey) ?: @"";
}

- (void)setKeyEquivalent:(NSString *)equivalent
{
    NSString *normalized = equivalent ?: @"";
    if ([self.keyEquivalent isEqualToString:normalized])
        return;
    objc_setAssociatedObject(self, &PearsButtonKeyEquivalentKey, normalized,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    [PearsButtonCell(self) setKeyEquivalent:normalized];
    [self setNeedsDisplay:YES];
}

- (NSUInteger)keyEquivalentModifierMask
{
    NSNumber *mask = objc_getAssociatedObject(self, &PearsButtonKeyEquivalentModifierMaskKey);
    return mask == nil ? 0 : mask.unsignedIntegerValue;
}

- (void)setKeyEquivalentModifierMask:(NSUInteger)mask
{
    if (self.keyEquivalentModifierMask == mask)
        return;
    objc_setAssociatedObject(self, &PearsButtonKeyEquivalentModifierMaskKey, @(mask),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [PearsButtonCell(self) setKeyEquivalentModifierMask:mask];
}

- (BOOL)performKeyEquivalent:(NSEvent *)event
{
    NSString *equivalent = self.keyEquivalent;
    if (event != nil && event.type == NSEventTypeKeyDown &&
        self.isEnabled && !self.isHiddenOrHasHiddenAncestor &&
        (event.keyCode == 36 || event.keyCode == 76) &&
        ([equivalent isEqualToString:@"\r"] ||
         [equivalent isEqualToString:@"\n"]) &&
        event.modifierFlags == self.keyEquivalentModifierMask) {
        [self performClick:event];
        return YES;
    }
    if (event != nil && event.type == NSEventTypeKeyDown &&
        event.keyCode == 53 && [equivalent isEqualToString:@"\033"] &&
        event.modifierFlags == self.keyEquivalentModifierMask &&
        self.isEnabled && !self.isHiddenOrHasHiddenAncestor) {
        [self performClick:event];
        return YES;
    }
    if (equivalent.length == 0 || !self.isEnabled || self.isHiddenOrHasHiddenAncestor ||
        event == nil || event.type != NSEventTypeKeyDown)
        return NO;

    NSString *characters = event.charactersIgnoringModifiers;
    if (characters.length == 0 ||
        [characters caseInsensitiveCompare:equivalent] != NSOrderedSame ||
        event.modifierFlags != self.keyEquivalentModifierMask)
        return NO;

    [self performClick:event];
    return YES;
}

- (void)drawRect:(NSRect)dirtyRect
{
    [super drawRect:dirtyRect];

    CGContextRef context = [NSGraphicsContext currentContext].CGContext;
    if (context == NULL)
        return;

    NSRect bounds = self.bounds;
    PearsButtonDrawBezel(self, context, bounds);
    if ((self.highlightsBy != 0 &&
         ([objc_getAssociatedObject(self, &PearsButtonPressedInsideKey) boolValue] ||
          [objc_getAssociatedObject(self, &PearsButtonHighlightedKey) boolValue])) ||
        objc_getAssociatedObject(self, &PearsButtonKeyboardTrackingKey) != nil) {
        CGContextSaveGState(context);
        CGContextSetRGBFillColor(context, 0.0, 0.0, 0.0, 0.12);
        NSRectFill(bounds);
        CGContextRestoreGState(context);
    }
    if (self.isEnabled && self.window.firstResponder == self) {
        [[NSColor selectedControlColor] setStroke];
        NSFrameRect(NSInsetRect(bounds, 1.0, 1.0));
    }
    NSCellImagePosition imagePosition = self.imagePosition;
    NSImage *image = self.showsStateBy != 0 && self.state != 0 &&
        self.alternateImage != nil ?
        self.alternateImage : self.image;
    BOOL imagePositionSupported = imagePosition == NSImageOnly ||
        imagePosition == NSImageLeft || imagePosition == NSImageRight ||
        imagePosition == NSImageBelow || imagePosition == NSImageAbove ||
        imagePosition == NSImageOverlaps || imagePosition == NSImageLeading ||
        imagePosition == NSImageTrailing;
    if (!imagePositionSupported)
        image = nil;
    // NSNoImage suppresses artwork only; the title remains part of the control.
    BOOL titleVisible = imagePosition != NSImageOnly;
    BOOL imageOnRight = imagePosition == NSImageRight ||
        (imagePosition == NSImageLeading &&
         self.userInterfaceLayoutDirection == 1) ||
        (imagePosition == NSImageTrailing &&
         self.userInterfaceLayoutDirection != 1);
    BOOL imageAbove = imagePosition == NSImageAbove;
    BOOL imageBelow = imagePosition == NSImageBelow;
    BOOL imageOverlaps = imagePosition == NSImageOverlaps;
    static const double contentInsets[] = { 5.0, 4.0, 3.0 };
    NSUInteger sizeIndex = self.controlSize < 3 ? self.controlSize : 0;
    double inset = (self.isBordered ? contentInsets[sizeIndex] : 2.0);
    double textLeft = bounds.origin.x + inset;
    NSRect contentBounds = NSInsetRect(bounds, inset, inset);
    if (self.buttonType == NSButtonTypeSwitch ||
        self.buttonType == NSButtonTypeRadio) {
        NSRect mark = NSMakeRect(contentBounds.origin.x, NSMidY(contentBounds) - 6.5,
                                 13.0, 13.0);
        if (self.buttonType == NSButtonTypeRadio) {
            [[NSColor controlBackgroundColor] setFill];
            CGContextFillEllipseInRect(context, mark);
            CGContextSetRGBStrokeColor(context, 0.35, 0.35, 0.38, 1.0);
            CGContextStrokeEllipseInRect(context, mark);
            if (self.state != 0) {
                NSRect dot = NSInsetRect(mark, 3.5, 3.5);
                [(self.contentTintColor ?: [NSColor selectedControlColor]) setFill];
                CGContextFillEllipseInRect(context, dot);
            }
        } else {
            CGContextSetRGBFillColor(context, 1.0, 1.0, 1.0, 1.0);
            CGContextFillRect(context, mark);
            CGContextSetRGBStrokeColor(context, 0.35, 0.35, 0.38, 1.0);
            CGContextStrokeRect(context, mark);
            if (self.state == 1) {
                CGContextSetRGBStrokeColor(context, 0.12, 0.12, 0.14, 1.0);
                CGContextSetLineWidth(context, 1.8);
                CGContextMoveToPoint(context, mark.origin.x + 2.5, mark.origin.y + 6.5);
                CGContextAddLineToPoint(context, mark.origin.x + 5.5, mark.origin.y + 3.0);
                CGContextAddLineToPoint(context, mark.origin.x + 10.5, mark.origin.y + 10.0);
                CGContextStrokePath(context);
            } else if (self.state == -1) {
                [[NSColor selectedControlColor] setFill];
                NSRectFill(NSInsetRect(mark, 3.0, 5.5));
            }
        }
        contentBounds.origin.x += 18.0;
        contentBounds.size.width = fmax(0.0, contentBounds.size.width - 18.0);
        textLeft = contentBounds.origin.x;
    }
    if (image != nil && image.isValid && image.size.width > 0.0 &&
        image.size.height > 0.0) {
        double imageWidth = contentBounds.size.width;
        double imageHeight = contentBounds.size.height;
        if (self.imageScaling == NSImageScaleNone) {
            imageWidth = fmin(image.size.width, contentBounds.size.width);
            imageHeight = fmin(image.size.height, contentBounds.size.height);
        } else if (self.imageScaling == NSImageScaleAxesIndependently) {
            imageWidth = fmin(image.size.width, contentBounds.size.width);
            imageHeight = fmin(image.size.height, contentBounds.size.height);
        } else {
            double scale = fmin(contentBounds.size.width / image.size.width,
                                contentBounds.size.height / image.size.height);
            if (self.imageScaling == NSImageScaleProportionallyDown)
                scale = fmin(1.0, scale);
            imageWidth = image.size.width * scale;
            imageHeight = image.size.height * scale;
        }
        double imageX = imageOnRight ? NSMaxX(contentBounds) - imageWidth :
            contentBounds.origin.x;
        double imageY = contentBounds.origin.y +
            (contentBounds.size.height - imageHeight) / 2.0;
        if (imageAbove || imageBelow || imageOverlaps) {
            imageX = contentBounds.origin.x + (contentBounds.size.width - imageWidth) / 2.0;
            imageY = imageBelow ? contentBounds.origin.y :
                NSMaxY(contentBounds) - imageHeight;
        }
        NSRect imageRect = NSMakeRect(imageX, imageY, imageWidth, imageHeight);
        [image drawInRect:imageRect
                 fromRect:NSZeroRect
                operation:NSCompositeSourceOver
                  fraction:self.isEnabled ? 1.0 : 0.5];
        if (imageAbove || imageBelow) {
            contentBounds.size.height = fmax(0.0, contentBounds.size.height -
                                                  imageHeight - 4.0);
            if (imageAbove)
                contentBounds.origin.y += imageHeight + 4.0;
            textLeft = contentBounds.origin.x;
        } else if (imageOverlaps) {
            textLeft = contentBounds.origin.x;
        } else if (!imageOnRight) {
            textLeft = imageX + imageWidth + 5.0;
            contentBounds.origin.x = textLeft;
            contentBounds.size.width = fmax(0.0, NSMaxX(bounds) - inset - textLeft);
        } else {
            contentBounds.size.width = fmax(0.0, imageX - inset - contentBounds.origin.x - 5.0);
        }
    }

    NSAttributedString *alternateTitle = self.attributedAlternateTitle;
    NSAttributedString *title = self.showsStateBy != 0 && self.state != 0 &&
        alternateTitle.length > 0 ?
        alternateTitle : self.attributedTitle;
    if (!titleVisible)
        title = [[NSAttributedString alloc] initWithString:@""];
    if (title.length == 0)
        return;

    NSMutableAttributedString *attributed = [title mutableCopy];
    CTLineRef line = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)attributed);
    if (line != NULL) {
        double ascent = 0.0;
        double descent = 0.0;
        double leading = 0.0;
        double textWidth = CTLineGetTypographicBounds(line, &ascent, &descent, &leading);
        double availableWidth = fmax(0.0, contentBounds.size.width);
        double textX = image == nil ?
            bounds.origin.x + fmax(inset, (bounds.size.width - textWidth) / 2.0) :
            (imageOverlaps ? contentBounds.origin.x +
                fmax(0.0, (contentBounds.size.width - textWidth) / 2.0) : textLeft);
        double baseline = contentBounds.origin.y +
            (contentBounds.size.height - (ascent + descent + leading)) / 2.0 + descent;
        if (textWidth > availableWidth && availableWidth > 0.0) {
            CGContextSaveGState(context);
            CGContextClipToRect(context, CGRectMake(textLeft, bounds.origin.y,
                                                    availableWidth, bounds.size.height));
            textX = textLeft;
        } else {
            CGContextSaveGState(context);
        }
        CGFloat component = self.isEnabled ? 0.12 : 0.48;
        NSColor *tint = self.contentTintColor;
        if (tint != nil && [tint respondsToSelector:@selector(setFill)])
            [tint setFill];
        else
            CGContextSetRGBFillColor(context, component, component, component, 1.0);
        CGContextSetTextPosition(context, textX, baseline);
        CTLineDraw(line, context);
        CGContextRestoreGState(context);
        CFRelease(line);
    }
}

- (BOOL)acceptsFirstResponder
{
    return self.isEnabled;
}

- (id)accessibilityRole
{
    if (self.buttonType == NSButtonTypeRadio)
        return NSAccessibilityRadioButtonRole;
    if (self.buttonType == NSButtonTypeSwitch)
        return NSAccessibilityCheckBoxRole;
    return NSAccessibilityButtonRole;
}

- (id)accessibilityRoleAttribute { return [self accessibilityRole]; }
- (NSString *)accessibilityTitle { return self.title; }

- (id)accessibilityValue
{
    if (self.state == -1)
        return @"mixed";
    return @(self.state != 0);
}

- (id)accessibilityValueAttribute { return [self accessibilityValue]; }
- (id)accessibilityTitleAttribute { return self.title; }
- (BOOL)isAccessibilityEnabled { return self.isEnabled; }
- (BOOL)accessibilityEnabled { return self.isEnabled; }
- (BOOL)isAccessibilityFocused { return self.window != nil &&
    self.window.firstResponder == self; }
- (BOOL)accessibilityFocused { return [self isAccessibilityFocused]; }
- (NSArray *)accessibilityActionNames { return @[@"AXPress"]; }

- (BOOL)accessibilityPerformPress
{
    if (!self.isEnabled || self.isHiddenOrHasHiddenAncestor)
        return NO;
    [self performClick:self];
    return YES;
}

- (BOOL)becomeFirstResponder
{
    if (![self acceptsFirstResponder] || ![super becomeFirstResponder])
        return NO;
    [self setNeedsDisplay:YES];
    return YES;
}

- (BOOL)resignFirstResponder
{
    objc_setAssociatedObject(self, &PearsButtonKeyboardTrackingKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
    return [super resignFirstResponder];
}

- (void)keyDown:(NSEvent *)event
{
    if (![self isEnabled] || self.isHiddenOrHasHiddenAncestor ||
        event.type != NSEventTypeKeyDown) {
        objc_setAssociatedObject(self, &PearsButtonKeyboardTrackingKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [super keyDown:event];
        return;
    }
    unsigned short keyCode = event.keyCode;
    if (keyCode != 49 && keyCode != 36 && keyCode != 76) {
        [super keyDown:event];
        return;
    }
    if ([objc_getAssociatedObject(self, &PearsButtonKeyboardTrackingKey) boolValue])
        return;
    objc_setAssociatedObject(self, &PearsButtonKeyboardTrackingKey, @(keyCode),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (void)keyUp:(NSEvent *)event
{
    NSNumber *trackedKey = objc_getAssociatedObject(self, &PearsButtonKeyboardTrackingKey);
    if (trackedKey == nil || event.type != NSEventTypeKeyUp ||
        trackedKey.unsignedShortValue != event.keyCode) {
        [super keyUp:event];
        return;
    }
    objc_setAssociatedObject(self, &PearsButtonKeyboardTrackingKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
    if (self.isEnabled && !self.isHiddenOrHasHiddenAncestor)
        [self performClick:event];
}

- (void)mouseDown:(NSEvent *)event
{
    if (!self.isEnabled)
        return;
    id cell = self.cell;
    if (cell != nil && [cell respondsToSelector:
            @selector(trackMouse:inRect:ofView:untilMouseUp:)]) {
        [super mouseDown:event];
        return;
    }
    if (event == nil)
        return;
    if (self.window != nil && ![self.window makeFirstResponder:self])
        return;
    PearsButtonUpdateTracking(self, YES, PearsButtonPointerIsInside(self, event));
}

- (void)mouseDragged:(NSEvent *)event
{
    if (![objc_getAssociatedObject(self, &PearsButtonTrackingKey) boolValue] ||
        event == nil)
        return;
    PearsButtonUpdateTracking(self, YES, PearsButtonPointerIsInside(self, event));
}

- (void)mouseUp:(NSEvent *)event
{
    if (![objc_getAssociatedObject(self, &PearsButtonTrackingKey) boolValue])
        return;
    BOOL shouldActivate = self.isEnabled && !self.isHiddenOrHasHiddenAncestor &&
        event != nil &&
        PearsButtonPointerIsInside(self, event);
    PearsButtonUpdateTracking(self, NO, NO);
    if (shouldActivate)
        [self performClick:event];
}

- (void)viewDidMoveToWindow
{
    [super viewDidMoveToWindow];
    [self invalidateIntrinsicContentSize];
}

@end
