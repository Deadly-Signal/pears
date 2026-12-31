// SPDX-License-Identifier: MIT
#import <AppKit/NSColorWell.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSColorPanel.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSPasteboard.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSHashTable.h>
#import <objc/runtime.h>

@protocol NSColorWellDraggingInfo <NSObject>
- (NSPasteboard *)draggingPasteboard;
- (NSPoint)draggingLocation;
- (unsigned long long)draggingSourceOperationMask;
@end

@protocol NSColorWellProviderInvalidation <NSObject>
- (void)setColor:(NSColor *)color;
- (void)setImage:(NSImage *)image;
- (void)setActive:(BOOL)active;
- (void)setEnabled:(BOOL)enabled;
- (void)setBordered:(BOOL)bordered;
- (void)setShowsMixedState:(signed char)showsMixedState;
- (void)setSupportsAlpha:(signed char)supportsAlpha;
- (void)setStyle:(long long)style;
- (void)setMouseInside:(signed char)inside;
- (void)setMaxGain:(double)gain;
- (void)setHasPullDownBehavior:(signed char)behavior;
- (void)setNeedsDisplay:(BOOL)needsDisplay;
@end

@interface NSPasteboard (NSColorWellDropReading)
- (id)propertyListForType:(NSString *)type;
@end

enum {
    NSColorWellDragOperationGeneric = 4
};

static NSString *NSColorWellPasteboardType(void)
{
    // NSColorPboardType is the legacy Tahoe color-drag type.
    return @"NSColor";
}

static char NSColorWellActivationColorKey;
static char NSColorWellLastActiveKey;
static NSHashTable *NSColorWellSharedInstances;

// TODO: Wire the stored pull-down target/action and tracking-area ivars when
// the popover/tracking backend is available. Accessibility actions likewise
// require that interface; ordinary activation and color changes are supported.
static NSHashTable *NSColorWellInstances(void)
{
    if (NSColorWellSharedInstances == nil)
        NSColorWellSharedInstances = [NSHashTable weakObjectsHashTable];
    return NSColorWellSharedInstances;
}

static BOOL NSColorWellColorsMatch(NSColor *left, NSColor *right)
{
    if (left == right)
        return YES;
    if (left.patternImage != nil || right.patternImage != nil)
        return left.patternImage != nil &&
               left.patternImage == right.patternImage &&
               left.alphaComponent == right.alphaComponent;
    return left != nil && right != nil &&
           left.redComponent == right.redComponent &&
           left.greenComponent == right.greenComponent &&
           left.blueComponent == right.blueComponent &&
           left.alphaComponent == right.alphaComponent;
}

@implementation NSColorWell

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        _color = [[NSColor whiteColor] copy];
        _cwFlags.isBordered = 1;
        _maxGain = 1.0;
        [NSColorWellInstances() addObject:self];
    }
    return self;
}

+ (instancetype)colorWellWithStyle:(long long)style
{
    NSColorWell *well = [[self alloc] initWithFrame:NSZeroRect];
    well.colorWellStyle = style;
    return well;
}

- (NSColor *)color { return _color; }

- (void)setColor:(NSColor *)color
{
    if (color != nil && !_supportsAlpha && color.alphaComponent != 1.0) {
        color = [NSColor colorWithCalibratedRed:color.redComponent
                                          green:color.greenComponent
                                           blue:color.blueComponent
                                          alpha:1.0];
    }
    if (NSColorWellColorsMatch(_color, color))
        return;
    _color = [color copy];
    if (self.isActive) {
        NSColorPanel *panel = [NSColorPanel sharedColorPanel];
        if (panel.target == self)
            panel.color = _color;
    }
    [self setNeedsDisplay:YES];
}

- (id)objectValue { return self.color; }
- (void)setObjectValue:(id)value { self.color = value; }

- (BOOL)isActive { return _cwFlags.isActive != 0; }

- (void)setNeedsDisplay:(BOOL)needsDisplay
{
    id<NSColorWellProviderInvalidation> provider =
        (id<NSColorWellProviderInvalidation>)_visualProvider;
    if (provider != nil) {
        if ([provider respondsToSelector:@selector(setColor:)])
            [provider setColor:_color];
        if ([provider respondsToSelector:@selector(setImage:)])
            [provider setImage:_image];
        if ([provider respondsToSelector:@selector(setActive:)])
            [provider setActive:self.isActive];
        if ([provider respondsToSelector:@selector(setEnabled:)])
            [provider setEnabled:self.isEnabled];
        if ([provider respondsToSelector:@selector(setBordered:)])
            [provider setBordered:self.isBordered];
        if ([provider respondsToSelector:@selector(setShowsMixedState:)])
            [provider setShowsMixedState:self.showsMixedState];
        if ([provider respondsToSelector:@selector(setSupportsAlpha:)])
            [provider setSupportsAlpha:self.supportsAlpha];
        if ([provider respondsToSelector:@selector(setStyle:)])
            [provider setStyle:self.colorWellStyle];
        if ([provider respondsToSelector:@selector(setMouseInside:)])
            [provider setMouseInside:_mouseInside];
        if ([provider respondsToSelector:@selector(setMaxGain:)])
            [provider setMaxGain:_maxGain];
        if ([provider respondsToSelector:@selector(setHasPullDownBehavior:)])
            [provider setHasPullDownBehavior:_pulldownAction != NULL];
        if (!needsDisplay)
            return;
        if ([provider respondsToSelector:@selector(setNeedsDisplay:)]) {
            [provider setNeedsDisplay:YES];
            return;
        }
    }
    [super setNeedsDisplay:needsDisplay];
}

- (void)activate:(BOOL)activate
{
    if (!self.isEnabled)
        activate = NO;
    if (_cwFlags.isActive == (activate ? 1 : 0))
        return;

    NSColorPanel *panel = [NSColorPanel sharedColorPanel];
    if (activate) {
        // The shared panel has a single destination. Deactivate any previous
        // well before replacing that destination so its highlight and alpha
        // policy cannot remain stale.
        NSArray *wells = [NSColorWellInstances() allObjects];
        for (NSColorWell *candidate in wells) {
            if (candidate != self && candidate.isActive)
                [candidate activate:NO];
        }
        objc_setAssociatedObject(self, &NSColorWellActivationColorKey,
                                 [_color copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        _cwFlags.isActive = 1;
        panel.continuous = self.isContinuous;
        panel.target = self;
        panel.action = @selector(_colorPanelDidChange:);
        panel.color = _color;
        objc_setAssociatedObject(panel, &NSColorWellLastActiveKey, self,
                                 OBJC_ASSOCIATION_ASSIGN);
        [NSColorWell _updateSharedPanelShowsAlpha];
        if (_orderColorPanelOnActivate)
            [panel makeKeyAndOrderFront:self];
    } else {
        NSColor *initialColor = objc_getAssociatedObject(
            self, &NSColorWellActivationColorKey);
        BOOL changed = !NSColorWellColorsMatch(initialColor, _color);
        _cwFlags.isActive = 0;
        if (panel.target == self) {
            NSColorWell *nextActive = objc_getAssociatedObject(
                panel, &NSColorWellLastActiveKey);
            if (nextActive == self || !nextActive.isActive)
                nextActive = nil;
            if (nextActive == nil) {
                for (NSColorWell *candidate in NSColorWellInstances()) {
                    if (candidate != self && candidate.isActive) {
                        nextActive = candidate;
                        break;
                    }
                }
            }
            panel.target = nextActive;
            panel.action = nextActive == nil ? NULL : @selector(_colorPanelDidChange:);
            objc_setAssociatedObject(panel, &NSColorWellLastActiveKey, nextActive,
                                     OBJC_ASSOCIATION_ASSIGN);
        }
        [NSColorWell _updateSharedPanelShowsAlpha];
        if (changed && !self.isContinuous)
            (void)[self sendAction:self.action to:self.target];
        objc_setAssociatedObject(self, &NSColorWellActivationColorKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    [self setNeedsDisplay:YES];
}

- (void)deactivate { [self activate:NO]; }

- (void)setEnabled:(BOOL)enabled
{
    if (self.isEnabled == enabled)
        return;
    [super setEnabled:enabled];
    if (!enabled)
        [self deactivate];
    [self setNeedsDisplay:YES];
}

- (BOOL)isBordered { return _cwFlags.isBordered != 0; }
- (void)setBordered:(BOOL)bordered
{
    _cwFlags.isBordered = bordered ? 1 : 0;
    [self setNeedsDisplay:YES];
}

- (long long)colorWellStyle { return _colorWellStyle; }
- (void)setColorWellStyle:(long long)style
{
    if (_colorWellStyle == style)
        return;
    _colorWellStyle = style;
    // Push the changed style to an installed provider and redraw its surface.
    if (self.isActive)
        [NSColorWell _updateSharedPanelShowsAlpha];
    [self setNeedsDisplay:YES];
}

- (NSImage *)image { return _image; }
- (void)setImage:(NSImage *)image
{
    if (_image == image)
        return;
    _image = image;
    [self setNeedsDisplay:YES];
}

- (BOOL)isContinuous { return !_cwFlags.isNotContinuous; }
- (void)setContinuous:(BOOL)continuous
{
    if (self.isContinuous == continuous)
        return;
    _cwFlags.isNotContinuous = continuous ? 0 : 1;
    if (self.isActive)
        [NSColorPanel sharedColorPanel].continuous = continuous;
}

- (signed char)supportsAlpha { return _supportsAlpha != 0; }
- (void)setSupportsAlpha:(signed char)supportsAlpha
{
    if (_supportsAlpha == (supportsAlpha != 0))
        return;
    _supportsAlpha = supportsAlpha != 0;
    if (!_supportsAlpha && _color.alphaComponent != 1.0)
        self.color = _color;
    if (self.isActive)
        [NSColorWell _updateSharedPanelShowsAlpha];
    [self setNeedsDisplay:YES];
}

- (signed char)showsMixedState { return _showsMixedState != 0; }
- (void)setShowsMixedState:(signed char)showsMixedState
{
    if (_showsMixedState == (showsMixedState != 0))
        return;
    _showsMixedState = showsMixedState != 0;
    [self setNeedsDisplay:YES];
}

- (signed char)orderColorPanelOnActivate
{
    return _orderColorPanelOnActivate != 0;
}
- (void)setOrderColorPanelOnActivate:(signed char)value
{
    _orderColorPanelOnActivate = value != 0;
}

- (void)acceptColor:(NSColor *)color atPoint:(NSPoint)point
{
    (void)point;
    if (!self.isEnabled || color == nil || NSColorWellColorsMatch(_color, color))
        return;
    self.color = color;
    if (self.isContinuous)
        (void)[self sendAction:self.action to:self.target];
}

- (unsigned long long)draggingEntered:(id)draggingInfo
{
    if (!self.isEnabled || draggingInfo == nil ||
        ![draggingInfo respondsToSelector:@selector(draggingPasteboard)])
        return 0;

    NSPasteboard *pasteboard =
        [(id<NSColorWellDraggingInfo>)draggingInfo draggingPasteboard];
    NSString *type = [pasteboard
        availableTypeFromArray:@[NSColorWellPasteboardType()]];
    if (type == nil)
        return 0;

    unsigned long long sourceMask = NSColorWellDragOperationGeneric;
    if ([draggingInfo respondsToSelector:
            @selector(draggingSourceOperationMask)])
        sourceMask =
            [(id<NSColorWellDraggingInfo>)draggingInfo
                draggingSourceOperationMask];
    // Tahoe accepts color drops only when the source offers the generic
    // operation; don't advertise an operation the source explicitly refused.
    return sourceMask & NSColorWellDragOperationGeneric;
}

- (BOOL)performDragOperation:(id)draggingInfo
{
    if (!self.isEnabled || draggingInfo == nil ||
        ![draggingInfo respondsToSelector:@selector(draggingPasteboard)])
        return NO;

    NSPasteboard *pasteboard =
        [(id<NSColorWellDraggingInfo>)draggingInfo draggingPasteboard];
    NSString *type = [pasteboard
        availableTypeFromArray:@[NSColorWellPasteboardType()]];
    if (type == nil)
        return NO;

    // NSColorPboardType is represented by an NSColor object in the
    // property-list API. Do not pass arbitrary property-list values to
    // setColor:, whose component accessors assume a real color instance.
    id value = [pasteboard propertyListForType:type];
    if (![value isKindOfClass:[NSColor class]])
        return NO;

    NSPoint point = NSZeroPoint;
    if ([draggingInfo respondsToSelector:@selector(draggingLocation)])
        point = [(id<NSColorWellDraggingInfo>)draggingInfo draggingLocation];
    [self acceptColor:value atPoint:point];
    return YES;
}

- (void)takeColorFrom:(id)sender
{
    NSColor *color = nil;
    if ([sender isKindOfClass:[NSColor class]])
        color = sender;
    else if ([sender respondsToSelector:@selector(color)])
        color = [sender color];
    if (color != nil)
        [self acceptColor:color atPoint:NSZeroPoint];
}

- (id)_takeColorFrom:(id)sender andSendAction:(signed char)sendAction
{
    NSColor *color = [sender isKindOfClass:[NSColor class]] ? sender :
        ([sender respondsToSelector:@selector(color)] ? [sender color] : nil);
    if (color == nil || !self.isEnabled)
        return nil;
    BOOL changed = !NSColorWellColorsMatch(_color, color);
    self.color = color;
    if (changed && sendAction)
        (void)[self sendAction:self.action to:self.target];
    return self;
}

- (id)_takeColorFromAndSendActionIfContinuous:(id)sender
{
    return [self _takeColorFrom:sender andSendAction:(signed char)self.isContinuous];
}

- (id)_takeColorFromDoAction:(id)sender
{
    return [self _takeColorFrom:sender andSendAction:1];
}

- (void)_colorPanelDidChange:(NSColorPanel *)panel
{
    if (panel != [NSColorPanel sharedColorPanel] || !self.isActive ||
        panel.target != self)
        return;
    [self acceptColor:panel.color atPoint:NSZeroPoint];
}

+ (void)colorPanelColorChanged:(id)sender
{
    NSColorPanel *panel = [sender isKindOfClass:[NSColorPanel class]] ? sender :
        [NSColorPanel sharedColorPanel];
    NSColor *color = [sender isKindOfClass:[NSColor class]] ? sender : panel.color;
    if (panel == nil || color == nil)
        return;

    // Snapshot the weak table because an action can release or create wells.
    NSArray *wells = [NSColorWellInstances() allObjects];
    for (NSColorWell *well in wells) {
        if (well.isActive && panel.target == well)
            [well acceptColor:color atPoint:NSZeroPoint];
    }
}

+ (void)_deactivateAllColorWells
{
    NSArray *wells = [NSColorWellInstances() allObjects];
    for (NSColorWell *well in wells) {
        if (well.isActive)
            [well deactivate];
    }
}

+ (void)_updateSharedPanelShowsAlpha
{
    BOOL supportsAlpha = NO;
    for (NSColorWell *well in NSColorWellInstances()) {
        if (!well.isActive)
            continue;
        if (!well.supportsAlpha) {
            supportsAlpha = NO;
            break;
        }
        supportsAlpha = YES;
    }
    [NSColorPanel sharedColorPanel].showsAlpha = supportsAlpha;
}

- (void)performClick:(id)sender
{
    (void)sender;
    if (!self.isEnabled)
        return;
    [self activate:YES];
}

- (void)mouseDown:(id)event
{
    (void)event;
    if (self.isEnabled)
        [self activate:YES];
}

- (void)keyDown:(NSEvent *)event
{
    if (!self.isEnabled) {
        [super keyDown:event];
        return;
    }

    NSString *characters = event.charactersIgnoringModifiers;
    if ([characters isEqualToString:@" "] ||
        [characters isEqualToString:@"\r"] ||
        [characters isEqualToString:@"\n"]) {
        [self activate:YES];
        return;
    }
    if ([characters isEqualToString:@"\033"]) {
        [self deactivate];
        return;
    }
    [super keyDown:event];
}

- (void)mouseExited:(id)event
{
    (void)event;
    _mouseInside = 0;
    [self setNeedsDisplay:YES];
}

- (void)mouseEntered:(id)event
{
    (void)event;
    _mouseInside = 1;
    [self setNeedsDisplay:YES];
}

- (void)drawRect:(NSRect)rect
{
    (void)rect;
    NSRect swatchRect = self.bounds;
    if (_cwFlags.isBordered) {
        double inset = fmin(2.0, fmin(swatchRect.size.width,
                                     swatchRect.size.height) * 0.1);
        swatchRect = NSInsetRect(swatchRect, inset, inset);
    }
    if (_showsMixedState) {
        NSRect left = swatchRect;
        left.size.width *= 0.5;
        NSRect right = swatchRect;
        right.origin.x += right.size.width * 0.5;
        right.size.width *= 0.5;
        NSColor *mixedColor = _color ?: [NSColor whiteColor];
        [mixedColor setFill];
        NSRectFill(left);
        [[NSColor grayColor] setFill];
        NSRectFill(right);
    } else if (_color != nil) {
        [_color setFill];
        NSRectFill(swatchRect);
    }
    if (_cwFlags.isBordered) {
        NSColor *border = self.isActive ? [NSColor selectedControlColor]
                                       : [NSColor grayColor];
        [border setStroke];
        NSFrameRect(self.bounds);
    }
    if (_image != nil) {
        NSRect imageRect = NSMakeRect(swatchRect.origin.x + swatchRect.size.width * 0.25,
                                      swatchRect.origin.y + swatchRect.size.height * 0.25,
                                      swatchRect.size.width * 0.5,
                                      swatchRect.size.height * 0.5);
        [_image drawInRect:imageRect fromRect:NSZeroRect
                 operation:NSCompositeSourceOver fraction:1.0];
    }
}

@end
