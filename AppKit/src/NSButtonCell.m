// SPDX-License-Identifier: MIT
#import <AppKit/NSButtonCell.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSSound.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphicsContext.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSNumber.h>
#import <CoreGraphics/CGContext.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <math.h>

static char PearsButtonCellImagePositionKey;
static char PearsButtonCellShowsStateByKey;
static char PearsButtonCellHighlightsByKey;

@implementation NSButtonCell

- (instancetype)initTextCell:(NSString *)string
{
    self = [super initTextCell:string];
    if (self != nil) {
        _buttonType = NSButtonTypeMomentaryPushIn;
        _bezelStyle = NSBezelStyleAutomatic;
        _bcFlags.bordered = 1;
        [self setBordered:YES];
        _bcFlags.pushIn = 1;
        _bcFlags2.imageScaling = NSImageScaleProportionallyDown;
        [self setImagePosition:NSImageLeft];
    }
    return self;
}

- (instancetype)initImageCell:(NSImage *)image
{
    self = [self initTextCell:@""];
    if (self != nil) {
        self.image = image;
        [self setImagePosition:NSImageOnly];
    }
    return self;
}

- (NSButtonType)buttonType { return (NSButtonType)_buttonType; }
- (void)setButtonType:(NSButtonType)type
{
    if (type > NSButtonTypeMultiLevelAccelerator) type = NSButtonTypeMomentaryPushIn;
    _buttonType = type;
    if (type == NSButtonTypeSwitch || type == NSButtonTypeRadio)
        _cFlags.allowsMixedState = 0;
    if (!_cFlags.allowsMixedState && _cFlags.inMixedState) [self setState:0];
}
- (NSBezelStyle)bezelStyle { return (NSBezelStyle)_bezelStyle; }
- (void)setBezelStyle:(NSBezelStyle)style
{
    if (style > NSInlineBezelStyle) style = NSBezelStyleAutomatic;
    _bezelStyle = style;
}
- (NSString *)alternateTitle
{
    return [_altContents isKindOfClass:[NSString class]] ? _altContents : @"";
}
- (void)setAlternateTitle:(NSString *)title
{
    _altContents = [title isKindOfClass:[NSString class]] ? [title copy] : @"";
}
- (NSAttributedString *)attributedAlternateTitle
{
    if ([_altContents isKindOfClass:[NSAttributedString class]])
        return (NSAttributedString *)_altContents;
    return [[NSAttributedString alloc] initWithString:self.alternateTitle];
}
- (void)setAttributedAlternateTitle:(NSAttributedString *)title
{
    _altContents = [title isKindOfClass:[NSAttributedString class]]
        ? (NSString *)[title copy] : @"";
}
- (NSImage *)alternateImage
{
    return [_alternateImageOrKeyEquivalentFont isKindOfClass:[NSImage class]] ?
        _alternateImageOrKeyEquivalentFont : nil;
}
- (void)setAlternateImage:(NSImage *)image
{
    _alternateImageOrKeyEquivalentFont =
        [image isKindOfClass:[NSImage class]] ? image : nil;
}
- (NSString *)keyEquivalent { return _keyEquivalent ?: @""; }
- (void)setKeyEquivalent:(NSString *)key
{
    _keyEquivalent = [key isKindOfClass:[NSString class]] ? [key copy] : @"";
}
- (NSUInteger)keyEquivalentModifierMask
{
    return _bcFlags2.keyEquivalentModifierMask;
}
- (void)setKeyEquivalentModifierMask:(NSUInteger)mask
{
    _bcFlags2.keyEquivalentModifierMask = (unsigned int)(mask & 0xffffffU);
}
- (NSUInteger)imagePosition
{
    NSNumber *position = objc_getAssociatedObject(self, &PearsButtonCellImagePositionKey);
    return position == nil ? NSImageLeft : position.unsignedIntegerValue;
}
- (void)setImagePosition:(NSUInteger)position
{
    if (position > NSImageTrailing) return;
    objc_setAssociatedObject(self, &PearsButtonCellImagePositionKey, @(position),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _bcFlags.imageOverlaps = position == NSImageOverlaps;
    _bcFlags.imageAndText = position != NSImageOnly && position != NSNoImage;
    _bcFlags.horizontal = position == NSImageLeft || position == NSImageRight ||
        position == NSImageLeading || position == NSImageTrailing;
    _bcFlags.bottomOrLeft = position == NSImageLeft || position == NSImageBelow ||
        position == NSImageLeading;
}
- (NSRect)imageRectForBounds:(NSRect)bounds
{
    if (self.image == nil || self.imagePosition == NSNoImage)
        return NSZeroRect;
    NSSize imageSize = self.image.size;
    if (imageSize.width <= 0.0 || imageSize.height <= 0.0 ||
        bounds.size.width <= 0.0 || bounds.size.height <= 0.0)
        return NSZeroRect;

    NSCellImagePosition position = (NSCellImagePosition)self.imagePosition;
    if (position == NSImageLeft || position == NSImageRight ||
        position == NSImageLeading || position == NSImageTrailing) {
        double widthLimit = fmax(0.0, bounds.size.width * 0.5);
        if (imageSize.width > widthLimit) {
            double scale = widthLimit / imageSize.width;
            imageSize.width *= scale;
            imageSize.height *= scale;
        }
    } else if (position == NSImageAbove || position == NSImageBelow ||
               position == NSImageOverlaps || position == NSImageOnly) {
        double scale = fmin(1.0, fmin(bounds.size.width / imageSize.width,
                                     bounds.size.height / imageSize.height));
        imageSize.width *= scale;
        imageSize.height *= scale;
    }

    NSRect imageRect = NSMakeRect(
        bounds.origin.x + (bounds.size.width - imageSize.width) / 2.0,
        bounds.origin.y + (bounds.size.height - imageSize.height) / 2.0,
        imageSize.width, imageSize.height);
    if (position == NSImageLeft || position == NSImageLeading)
        imageRect.origin.x = bounds.origin.x;
    else if (position == NSImageRight || position == NSImageTrailing)
        imageRect.origin.x = NSMaxX(bounds) - imageSize.width;
    else if (position == NSImageAbove)
        imageRect.origin.y = NSMaxY(bounds) - imageSize.height;
    else if (position == NSImageBelow)
        imageRect.origin.y = bounds.origin.y;
    if ((position == NSImageLeading && self.userInterfaceLayoutDirection == 1) ||
        (position == NSImageTrailing && self.userInterfaceLayoutDirection != 1))
        imageRect.origin.x = NSMaxX(bounds) - imageSize.width;
    else if ((position == NSImageLeading && self.userInterfaceLayoutDirection != 1) ||
             (position == NSImageTrailing && self.userInterfaceLayoutDirection == 1))
        imageRect.origin.x = bounds.origin.x;
    return imageRect;
}
- (NSRect)titleRectForBounds:(NSRect)bounds
{
    NSCellImagePosition position = (NSCellImagePosition)self.imagePosition;
    if (position == NSNoImage || self.image == nil)
        return bounds;
    if (position == NSImageOnly)
        return NSZeroRect;
    if (position == NSImageOverlaps)
        return bounds;

    NSRect imageRect = [self imageRectForBounds:bounds];
    CGFloat gap = 4.0;
    if (position == NSImageAbove) {
        CGFloat top = imageRect.origin.y - gap;
        bounds.size.height = fmax(0.0, top - bounds.origin.y);
    } else if (position == NSImageBelow) {
        CGFloat top = NSMaxY(imageRect) + gap;
        CGFloat edge = NSMaxY(bounds);
        bounds.origin.y = top;
        bounds.size.height = fmax(0.0, edge - top);
    } else if (position == NSImageRight ||
               (position == NSImageLeading && self.userInterfaceLayoutDirection == 1) ||
               (position == NSImageTrailing && self.userInterfaceLayoutDirection != 1)) {
        CGFloat edge = imageRect.origin.x - gap;
        bounds.size.width = fmax(0.0, edge - bounds.origin.x);
    } else {
        CGFloat left = NSMaxX(imageRect) + gap;
        CGFloat edge = NSMaxX(bounds);
        bounds.origin.x = left;
        bounds.size.width = fmax(0.0, edge - left);
    }
    return bounds;
}
- (NSUInteger)imageScaling { return _bcFlags2.imageScaling; }
- (void)setImageScaling:(NSUInteger)scaling
{
    _bcFlags2.imageScaling = (unsigned int)(scaling <= 3 ? scaling : 0);
}
- (NSUInteger)controlSize { return _cFlags.controlSize; }
- (void)setControlSize:(NSUInteger)size
{
    _cFlags.controlSize = (unsigned int)(size <= 2 ? size : 0);
}
- (BOOL)isTransparent { return _bcFlags.transparent; }
- (void)setTransparent:(BOOL)value { _bcFlags.transparent = value != NO; }
- (BOOL)showsBorderOnlyWhileMouseInside
{
    return _bcFlags2.showsBorderOnlyWhileMouseInside;
}
- (void)setShowsBorderOnlyWhileMouseInside:(BOOL)value
{
    _bcFlags2.showsBorderOnlyWhileMouseInside = value != NO;
}
- (NSSound *)sound { return _sound; }
- (void)setSound:(NSSound *)sound { _sound = sound; }
- (void)setPeriodicDelay:(float)delay interval:(float)interval
{
    if (!isfinite(delay) || delay < 0.0f) delay = 0.0f;
    if (!isfinite(interval) || interval < 0.0f) interval = 0.0f;
    _periodicDelay = (unsigned short)fmin(delay * 1000.0f, 65535.0f);
    _periodicInterval = (unsigned short)fmin(interval * 1000.0f, 65535.0f);
}
- (void)getPeriodicDelay:(float *)delay interval:(float *)interval
{
    if (delay != NULL) *delay = (float)_periodicDelay / 1000.0f;
    if (interval != NULL) *interval = (float)_periodicInterval / 1000.0f;
}
- (void)setNextState
{
    if (_buttonType == NSButtonTypeMomentaryPushIn ||
        _buttonType == NSButtonTypeMomentaryChange ||
        _buttonType == NSButtonTypeMomentaryLight)
        return;
    if (_cFlags.allowsMixedState && _buttonType != NSButtonTypeSwitch &&
        _buttonType != NSButtonTypeRadio)
        [self setState:self.state == 0 ? 1 : self.state == 1 ? -1 : 0];
    else
        [self setState:self.state == 0 ? 1 : 0];
}
- (NSUInteger)showsStateBy
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsButtonCellShowsStateByKey);
    return value == nil ? 1 : value.unsignedIntegerValue;
}
- (void)setShowsStateBy:(NSUInteger)value
{
    objc_setAssociatedObject(self, &PearsButtonCellShowsStateByKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSUInteger)highlightsBy
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsButtonCellHighlightsByKey);
    return value == nil ? 1 : value.unsignedIntegerValue;
}
- (void)setHighlightsBy:(NSUInteger)value
{
    objc_setAssociatedObject(self, &PearsButtonCellHighlightsByKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (BOOL)startTrackingAt:(NSPoint)point inView:(id)view
{
    BOOL canTrack = [super startTrackingAt:point inView:view];
    if (canTrack) self.highlighted = YES;
    return canTrack;
}
- (void)stopTracking:(NSPoint)lastPoint at:(NSPoint)point
               inView:(id)view mouseIsUp:(BOOL)mouseIsUp
{
    BOOL activated = mouseIsUp && self.isHighlighted && self.isEnabled;
    if (activated) {
        switch (self.buttonType) {
            case NSButtonTypePushOnPushOff:
            case NSButtonTypeToggle:
            case NSButtonTypeOnOff:
            case NSButtonTypeSwitch:
                [self setNextState];
                break;
            case NSButtonTypeRadio:
                [self setState:1];
                break;
            default:
                break;
        }
        if (_sound != nil) [_sound play];
    }
    [super stopTracking:lastPoint at:point inView:view mouseIsUp:mouseIsUp];
}
- (void)performClick:(id)sender
{
    (void)sender;
    BOOL momentaryState = self.buttonType == NSButtonTypeMomentaryChange ||
        self.buttonType == NSButtonTypeMomentaryLight;
    if (momentaryState)
        [self setState:1];
    switch (self.buttonType) {
        case NSButtonTypePushOnPushOff:
        case NSButtonTypeToggle:
        case NSButtonTypeOnOff:
        case NSButtonTypeSwitch:
            [self setNextState];
            break;
        case NSButtonTypeRadio:
            [self setState:1];
            break;
        default:
            break;
    }
    if (_sound != nil) [_sound play];
    (void)[self sendAction];
    if (momentaryState)
        [self setState:0];
}
- (void)drawWithFrame:(NSRect)frame inView:(id)view
{
    // TODO: Replace generic fallback bezel geometry/colors with Tahoe CoreUI
    // artwork metrics; text and image placement remain handled by NSCell.
    CGContextRef context = [NSGraphicsContext currentContext].CGContext;
    if (context == NULL || !isfinite(frame.origin.x) ||
        !isfinite(frame.origin.y) || !isfinite(frame.size.width) ||
        !isfinite(frame.size.height) || frame.size.width <= 0.0 ||
        frame.size.height <= 0.0)
        return;

    BOOL pressed = self.isHighlighted;
    BOOL drawsBezel = self.isBordered && !self.isTransparent &&
        !(self.showsBorderOnlyWhileMouseInside && !pressed);
    NSRect bezel = NSInsetRect(frame, 1.0, 1.0);
    NSBezelStyle style = self.bezelStyle;
    BOOL rounded = style == NSBezelStyleAutomatic ||
        style == NSRoundedBezelStyle || style == NSTexturedRoundedBezelStyle ||
        style == NSRoundRectBezelStyle || style == NSRoundedDisclosureBezelStyle;
    BOOL circular = style == NSCircularBezelStyle ||
        style == NSHelpButtonBezelStyle;
    BOOL recessed = style == NSRecessedBezelStyle;
    BOOL inlineStyle = style == NSInlineBezelStyle;
    CGFloat radius = style == NSRoundRectBezelStyle ||
        style == NSTexturedRoundedBezelStyle ? 3.0 : 6.0;

    if (drawsBezel && !inlineStyle) {
        NSColor *fill = [NSColor controlBackgroundColor];
        if (!self.isEnabled)
            fill = [NSColor colorWithCalibratedWhite:0.90 alpha:1.0];
        else if (pressed || self.state != 0)
            fill = [NSColor selectedControlColor];
        else if (recessed)
            fill = [NSColor colorWithCalibratedWhite:0.82 alpha:1.0];

        [fill setFill];
        if (circular) {
            CGContextFillEllipseInRect(context, bezel);
            CGContextSetRGBStrokeColor(context, 0.38, 0.38, 0.40, 1.0);
            CGContextSetLineWidth(context, 1.0);
            CGContextStrokeEllipseInRect(context, bezel);
        } else if (rounded) {
            CGFloat r = fmin(radius, fmin(bezel.size.width, bezel.size.height) / 2.0);
            CGFloat minX = bezel.origin.x;
            CGFloat maxX = NSMaxX(bezel);
            CGFloat minY = bezel.origin.y;
            CGFloat maxY = NSMaxY(bezel);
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
            CGContextFillPath(context);
            CGContextSetRGBStrokeColor(context, recessed ? 0.28 : 0.38,
                                       recessed ? 0.28 : 0.38,
                                       recessed ? 0.30 : 0.40, 1.0);
            CGContextSetLineWidth(context, style == NSThickSquareBezelStyle ?
                                  1.5 : 1.0);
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
            CGContextStrokePath(context);
        } else {
            NSRectFill(bezel);
            CGContextSetRGBStrokeColor(context, recessed ? 0.28 : 0.38,
                                       recessed ? 0.28 : 0.38,
                                       recessed ? 0.30 : 0.40, 1.0);
            CGContextSetLineWidth(context, style == NSThickerSquareBezelStyle ?
                                  2.0 : style == NSThickSquareBezelStyle ? 1.5 : 1.0);
            CGContextStrokeRect(context, bezel);
        }
    } else if (drawsBezel && inlineStyle) {
        CGContextSetRGBStrokeColor(context, 0.40, 0.40, 0.42, 1.0);
        CGContextSetLineWidth(context, 1.0);
        CGContextMoveToPoint(context, bezel.origin.x, bezel.origin.y + 0.5);
        CGContextAddLineToPoint(context, NSMaxX(bezel), bezel.origin.y + 0.5);
        CGContextStrokePath(context);
    }

    NSImage *savedImage = self.image;
    if (self.state != 0 && self.alternateImage != nil)
        self.image = self.alternateImage;
    [super drawInteriorWithFrame:[self drawingRectForBounds:frame] inView:view];
    self.image = savedImage;

    if (self.isEnabled && self.showsFirstResponder && self.focusRingType != 1 &&
        [self.controlView respondsToSelector:@selector(window)]) {
        id window = [self.controlView window];
        SEL responderSelector = sel_registerName("firstResponder");
        if ([window respondsToSelector:responderSelector] &&
            ((id (*)(id, SEL))objc_msgSend)(window, responderSelector) == self.controlView) {
            CGContextSetRGBStrokeColor(context, 0.20, 0.46, 0.86, 0.9);
            CGContextSetLineWidth(context, 2.0);
            CGContextStrokeRect(context, CGRectMake(frame.origin.x + 1.0,
                frame.origin.y + 1.0, fmax(0.0, frame.size.width - 2.0),
                fmax(0.0, frame.size.height - 2.0)));
        }
    }
}
- (void)drawInteriorWithFrame:(NSRect)frame inView:(id)view
{
    if (self.state != 0 && self.attributedAlternateTitle.length != 0) {
        NSAttributedString *saved = self.attributedStringValue;
        [self setAttributedStringValue:self.attributedAlternateTitle];
        [super drawInteriorWithFrame:frame inView:view];
        [self setAttributedStringValue:saved];
        return;
    }
    [super drawInteriorWithFrame:frame inView:view];
}
@end
