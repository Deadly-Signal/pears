// SPDX-License-Identifier: MIT
#import <AppKit/NSButtonCell.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSSound.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#import <math.h>

static char PearsButtonCellImagePositionKey;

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
    if (_cFlags.allowsMixedState)
        [self setState:self.state == 0 ? 1 : self.state == 1 ? -1 : 0];
    else
        [self setState:self.state == 0 ? 1 : 0];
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
    switch (self.buttonType) {
        case NSButtonTypePushOnPushOff:
        case NSButtonTypeToggle:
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
    if (self.buttonType == NSButtonTypeMomentaryChange ||
        self.buttonType == NSButtonTypeMomentaryLight)
        [self setState:0];
}
- (void)drawWithFrame:(NSRect)frame inView:(id)view
{
    // TODO: Recreate Tahoe's style-specific bezel and focus-ring drawing here.
    NSImage *saved = self.image;
    if (self.state != 0 && self.alternateImage != nil)
        self.image = self.alternateImage;
    [super drawWithFrame:frame inView:view];
    self.image = saved;
}
- (void)drawInteriorWithFrame:(NSRect)frame inView:(id)view
{
    if (self.state != 0 && self.alternateTitle.length != 0) {
        NSString *saved = self.title;
        self.title = self.alternateTitle;
        [super drawInteriorWithFrame:frame inView:view];
        self.title = saved;
        return;
    }
    [super drawInteriorWithFrame:frame inView:view];
}
@end
