// SPDX-License-Identifier: MIT
#import <AppKit/NSColorPanel.h>
#import <AppKit/NSColorList.h>
#import <AppKit/NSColorWell.h>
#import <AppKit/NSColorPicker.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSView.h>
#import <Foundation/NSBundle.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSUserDefaults.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <math.h>
#import "NSColorWellPrivate.h"

static NSColorPanel *NSColorPanelShared;
static NSInteger NSColorPanelDefaultMode;
static unsigned long long NSColorPanelDefaultPickerMask = 0xff;
static BOOL NSColorPanelLoadsExternalPickers = YES;
static NSMutableArray *NSColorPanelRegisteredPickerClasses;
static char NSColorPanelColorKey;
static char NSColorPanelModeKey;
static char NSColorPanelColorMaskKey;
static char NSColorPanelDeferredColorActionKey;
static char NSColorPanelExternalPickersLoadedKey;
static char NSColorPanelExternalPickerInstancesKey;
static char NSColorPanelActivePickerKey;
static char NSColorPanelBuiltinPickersKey;
static NSString * const NSColorPanelSavedModeKey = @"NSColorPanelMode";

static id NSColorPanelProvideView(id picker)
{
    SEL selector = NSSelectorFromString(@"provideNewView:");
    if (picker == nil || ![picker respondsToSelector:selector])
        return nil;
    return ((id (*)(id, SEL, BOOL))objc_msgSend)(picker, selector, NO);
}

static NSInteger NSColorPanelPickerMode(id picker)
{
    SEL selector = NSSelectorFromString(@"currentMode");
    if ([picker respondsToSelector:selector])
        return ((NSInteger (*)(id, SEL))objc_msgSend)(picker, selector);
    selector = NSSelectorFromString(@"mode");
    return [picker respondsToSelector:selector]
        ? ((NSInteger (*)(id, SEL))objc_msgSend)(picker, selector) : NSNotFound;
}

static BOOL NSColorPanelPickerSupportsMode(id picker, NSInteger mode)
{
    SEL selector = NSSelectorFromString(@"supportsMode:");
    return [picker respondsToSelector:selector]
        ? ((BOOL (*)(id, SEL, NSInteger))objc_msgSend)(picker, selector, mode)
        : NSColorPanelPickerMode(picker) == mode;
}

static double NSColorPanelPickerInsertionOrder(id picker)
{
    SEL selector = NSSelectorFromString(@"insertionOrder");
    return [picker respondsToSelector:selector]
        ? ((double (*)(id, SEL))objc_msgSend)(picker, selector) : 0.0;
}

NSString * const NSColorPanelColorDidChangeNotification =
    @"NSColorPanelColorDidChangeNotification";

static NSColor *NSColorPanelPickerColor(double hue, double saturation,
                                        double brightness, double alpha)
{
    hue -= floor(hue);
    double sector = hue * 6.0;
    double fraction = sector - floor(sector);
    double low = brightness * (1.0 - saturation);
    double descending = brightness * (1.0 - fraction * saturation);
    double ascending = brightness * (1.0 - (1.0 - fraction) * saturation);
    double red = 0.0, green = 0.0, blue = 0.0;
    switch ((int)floor(sector) % 6) {
        case 0: red = brightness; green = ascending; blue = low; break;
        case 1: red = descending; green = brightness; blue = low; break;
        case 2: red = low; green = brightness; blue = ascending; break;
        case 3: red = low; green = descending; blue = brightness; break;
        case 4: red = ascending; green = low; blue = brightness; break;
        default: red = brightness; green = low; blue = descending; break;
    }
    return [NSColor colorWithCalibratedRed:red green:green blue:blue alpha:alpha];
}

@interface PearsColorPanelPickerView : NSView
@end

// TODO: Replace only this fallback swatch view with Tahoe's native per-mode
// picker hierarchy when that UI backend is available. Picker state, color-list
// selection, and color changes are implemented locally; screen sampling is a
// separate NSColorSampler service.
@interface NSColorPanel (PearsColorPickerState)
- (NSArray *)pearsAttachedColorLists;
- (void)pearsInstallAccessoryView;
@end

@implementation PearsColorPanelPickerView

- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    NSRect bounds = self.bounds;
    NSUInteger columns = MAX(1, (NSUInteger)floor(bounds.size.width / 22.0));
    NSUInteger rows = MAX(1, (NSUInteger)floor(bounds.size.height / 22.0));
    double cellWidth = bounds.size.width / (double)columns;
    double cellHeight = bounds.size.height / (double)rows;
    NSInteger mode = [NSColorPanel sharedColorPanel].mode;
    for (NSUInteger row = 0; row < rows; row++) {
        double vertical = rows > 1 ? (double)row / (double)(rows - 1) : 0.5;
        for (NSUInteger column = 0; column < columns; column++) {
            double hue = (double)column / (double)columns;
            NSColor *color;
            if (mode == NSColorPanelModeGray) {
                color = [NSColor colorWithCalibratedWhite:vertical alpha:1.0];
            } else if (mode == NSColorPanelModeRGB) {
                double red = (double)column / (double)columns;
                double green = vertical;
                double blue = 0.5;
                color = [NSColor colorWithCalibratedRed:red green:green blue:blue alpha:1.0];
            } else if (mode == NSColorPanelModeCMYK) {
                double cyan = (double)column / (double)columns;
                double magenta = vertical;
                // Show the two independently varying CMYK components without
                // pretending the panel's color object retains CMYK storage.
                double yellow = 0.35;
                double black = 0.1;
                color = [NSColor colorWithCalibratedRed:(1.0 - cyan) * (1.0 - black)
                                                   green:(1.0 - magenta) * (1.0 - black)
                                                    blue:(1.0 - yellow) * (1.0 - black)
                                                   alpha:1.0];
            } else if ((mode == NSColorPanelModeColorList ||
                        mode == NSColorPanelModeCustomPalette ||
                        mode == NSColorPanelModeCrayon) &&
                       [NSColorPanel sharedColorPanel].pearsAttachedColorLists.count > 0) {
                NSArray *lists = [NSColorPanel sharedColorPanel].pearsAttachedColorLists;
                NSColorList *list = lists.firstObject;
                NSArray *keys = list.allKeys;
                NSUInteger index = row * columns + column;
                color = keys.count == 0 ? [NSColor grayColor] :
                    [list colorWithKey:keys[index % keys.count]];
            } else {
                color = NSColorPanelPickerColor(hue, 1.0 - vertical * 0.75,
                                                0.25 + vertical * 0.75, 1.0);
            }
            [color setFill];
            NSRect cell = NSMakeRect(bounds.origin.x + (double)column * cellWidth,
                                     bounds.origin.y + (double)row * cellHeight,
                                     cellWidth + 0.5, cellHeight + 0.5);
            NSRectFill(cell);
        }
    }
    [[NSColor grayColor] setStroke];
    NSFrameRect(bounds);
}

- (void)mouseDown:(NSEvent *)event
{
    NSRect bounds = self.bounds;
    if (bounds.size.width <= 0.0 || bounds.size.height <= 0.0)
        return;
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    double x = fmin(1.0, fmax(0.0,
        (point.x - bounds.origin.x) / bounds.size.width));
    double y = fmin(1.0, fmax(0.0,
        (point.y - bounds.origin.y) / bounds.size.height));
    NSColorPanel *panel = [NSColorPanel sharedColorPanel];
    double alpha = panel.showsAlpha ? panel.alpha : 1.0;
    NSColor *selected;
    if (panel.mode == NSColorPanelModeGray) {
        selected = [NSColor colorWithCalibratedWhite:y alpha:alpha];
    } else if (panel.mode == NSColorPanelModeRGB) {
        selected = [NSColor colorWithCalibratedRed:x green:y blue:0.5 alpha:alpha];
    } else if (panel.mode == NSColorPanelModeCMYK) {
        double black = 0.1;
        selected = [NSColor colorWithCalibratedRed:(1.0 - x) * (1.0 - black)
                                              green:(1.0 - y) * (1.0 - black)
                                               blue:(1.0 - 0.35) * (1.0 - black)
                                              alpha:alpha];
    } else {
        selected = NSColorPanelPickerColor(x, 1.0 - y * 0.75,
                                           0.25 + y * 0.75, alpha);
    }
    panel.color = selected;
}

@end

@implementation NSColorPanel

+ (NSColorPanel *)sharedColorPanel
{
    if (NSColorPanelShared == nil)
        NSColorPanelShared = [[self alloc] init];
    return NSColorPanelShared;
}

+ (BOOL)sharedColorPanelExists
{
    return NSColorPanelShared != nil;
}

+ (void)setPickerMode:(NSInteger)mode
{
    NSColorPanelDefaultMode = mode;
    if (NSColorPanelShared != nil)
        NSColorPanelShared.mode = mode;
}

+ (void)setPickerMask:(unsigned long)mask
{
    NSColorPanelDefaultPickerMask = (unsigned long long)mask;
    NSColorPanel *panel = NSColorPanelShared;
    if (panel == nil)
        return;
    (void)[panel setColorMask:(long long)NSColorPanelDefaultPickerMask];
}

+ (BOOL)loadsExternalColorPickers
{
    return NSColorPanelLoadsExternalPickers;
}

+ (void)registerColorPicker:(Class)pickerClass
{
    if (pickerClass == Nil)
        return;
    @synchronized(self) {
        if (NSColorPanelRegisteredPickerClasses == nil)
            NSColorPanelRegisteredPickerClasses = [[NSMutableArray alloc] init];
        if ([NSColorPanelRegisteredPickerClasses indexOfObjectIdenticalTo:pickerClass]
                == NSNotFound)
            [NSColorPanelRegisteredPickerClasses addObject:pickerClass];
    }
    if (NSColorPanelShared != nil) {
        objc_setAssociatedObject(NSColorPanelShared,
            &NSColorPanelExternalPickersLoadedKey, nil,
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [self warmupExternalColorPickersIfNecessary];
    }
}

+ (void)unregisterColorPicker:(Class)pickerClass
{
    if (pickerClass == Nil)
        return;
    @synchronized(self) {
        [NSColorPanelRegisteredPickerClasses
            removeObjectIdenticalTo:pickerClass];
    }
    NSColorPanel *panel = NSColorPanelShared;
    if (panel == nil)
        return;
    NSMutableArray *instances = objc_getAssociatedObject(panel,
        &NSColorPanelExternalPickerInstancesKey);
    for (id picker in [instances copy]) {
        if (![picker isKindOfClass:pickerClass])
            continue;
        [panel->_customPickerList removeObjectIdenticalTo:picker];
        if (objc_getAssociatedObject(panel, &NSColorPanelActivePickerKey) == picker) {
            objc_setAssociatedObject(panel, &NSColorPanelActivePickerKey, nil,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            [panel setMode:NSColorPanelModeNone];
        }
        [instances removeObjectIdenticalTo:picker];
    }
}

+ (NSArray *)registeredColorPickers
{
    @synchronized(self) {
        return [NSColorPanelRegisteredPickerClasses copy] ?: @[];
    }
}

+ (id)colorPickerForMode:(NSInteger)mode
{
    NSColorPanel *panel = [self sharedColorPanel];
    [self warmupExternalColorPickersIfNecessary];
    for (id picker in panel->_customPickerList)
        if (NSColorPanelPickerMode(picker) == mode)
            return picker;
    for (id picker in objc_getAssociatedObject(panel, &NSColorPanelBuiltinPickersKey))
        if (NSColorPanelPickerSupportsMode(picker, mode))
            return picker;
    return nil;
}

+ (void)setLoadsExternalColorPickers:(BOOL)loads
{
    NSColorPanelLoadsExternalPickers = loads != NO;
}

+ (void)warmupExternalColorPickersIfNecessary
{
    NSColorPanel *panel = [self sharedColorPanel];
    if (!NSColorPanelLoadsExternalPickers ||
        [objc_getAssociatedObject(panel, &NSColorPanelExternalPickersLoadedKey)
            boolValue])
        return;
    objc_setAssociatedObject(panel, &NSColorPanelExternalPickersLoadedKey, @YES,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    SEL allBundlesSelector = @selector(allBundles);
    if (![NSBundle respondsToSelector:allBundlesSelector])
        return;
    id bundles = ((id (*)(id, SEL))objc_msgSend)([NSBundle class],
                                                 allBundlesSelector);
    if (![bundles isKindOfClass:[NSArray class]])
        return;
    SEL principalClassSelector = @selector(principalClass);
    SEL pickerInitializer = NSSelectorFromString(
        @"initWithPickerMask:colorPanel:");
    NSMutableArray *pickerClasses = [[NSMutableArray alloc] init];
    [pickerClasses addObjectsFromArray:[self registeredColorPickers]];
    for (id bundle in bundles) {
        if (![bundle respondsToSelector:principalClassSelector])
            continue;
        Class pickerClass = ((Class (*)(id, SEL))objc_msgSend)(
            bundle, principalClassSelector);
        if (pickerClass != Nil &&
            [pickerClasses indexOfObjectIdenticalTo:pickerClass] == NSNotFound)
            [pickerClasses addObject:pickerClass];
    }
    for (id pickerClassObject in pickerClasses) {
        Class pickerClass = (Class)pickerClassObject;
        if (pickerClass == Nil ||
            ![pickerClass instancesRespondToSelector:pickerInitializer])
            continue;
        id picker = ((id (*)(id, SEL, unsigned long long, id))objc_msgSend)(
            [pickerClass alloc], pickerInitializer, ~0ULL, panel);
        if (picker != nil) {
            NSMutableArray *instances = objc_getAssociatedObject(
                panel, &NSColorPanelExternalPickerInstancesKey);
            if (instances == nil) {
                instances = [[NSMutableArray alloc] init];
                objc_setAssociatedObject(panel,
                    &NSColorPanelExternalPickerInstancesKey, instances,
                    OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
            [instances addObject:picker];
        }
        if (picker == nil)
            continue;
        NSMutableArray *pickers = panel->_customPickerList;
        if (pickers == nil) {
            pickers = [[NSMutableArray alloc] init];
            panel->_customPickerList = pickers;
        }
        if ([pickers indexOfObjectIdenticalTo:picker] == NSNotFound) {
            double order = NSColorPanelPickerInsertionOrder(picker);
            NSUInteger insertion = pickers.count;
            while (insertion > 0 &&
                   NSColorPanelPickerInsertionOrder(pickers[insertion - 1]) > order)
                insertion--;
            [pickers insertObject:picker atIndex:insertion];
        }
    }
}

- (instancetype)init
{
    self = [super initWithContentRect:NSMakeRect(0, 0, 280, 190)
                             styleMask:NSWindowStyleMaskTitled
                               backing:2 defer:NO];
    if (self != nil) {
        [self setColor:[NSColor blackColor]];
        _customPickerList = [[NSMutableArray alloc] init];
        NSNumber *savedMask = [[NSUserDefaults standardUserDefaults]
            objectForKey:@"NSColorPanelColorMask"];
        if ([savedMask isKindOfClass:[NSNumber class]])
            NSColorPanelDefaultPickerMask = (unsigned long long)
                MAX(0, savedMask.longLongValue);
        self.mode = NSColorPanelDefaultMode;
        (void)[self setColorMask:(long long)NSColorPanelDefaultPickerMask];
        _showsAlpha = 1;
        _continuous = 1;
        _pickerView = [[PearsColorPanelPickerView alloc]
            initWithFrame:NSMakeRect(0, 0, 280, 190)];
        self.contentView = _pickerView;
        NSColorPickerSliders *sliders = [[NSColorPickerSliders alloc]
            initWithPickerMask:0xff colorPanel:self];
        objc_setAssociatedObject(self, &NSColorPanelBuiltinPickersKey,
                                 @[sliders], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [self setMode:self.mode];
    }
    return self;
}

- (NSColor *)color
{
    return objc_getAssociatedObject(self, &NSColorPanelColorKey);
}
- (void)setColor:(NSColor *)color
{
    if (color == nil)
        return;
    /*
     * NSColor's scalar component accessors feed picker controls and the
     * panel's alpha/exposure UI. Reject malformed values before they enter
     * that state; Tahoe's color-setting path only proceeds for a valid color.
     */
    double red = color.redComponent;
    double green = color.greenComponent;
    double blue = color.blueComponent;
    double alpha = color.alphaComponent;
    if (!isfinite(red) || !isfinite(green) || !isfinite(blue) ||
        !isfinite(alpha))
        return;
    if (!self.showsAlpha && alpha != 1.0) {
        color = [NSColor colorWithCalibratedRed:red
                                         green:green
                                          blue:blue
                                         alpha:1.0];
        alpha = 1.0;
    }
    NSColor *previous = self.color;
    if (previous != nil && [previous isEqual:color])
        return;

    objc_setAssociatedObject(self, &NSColorPanelColorKey, [color copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    id activePicker = objc_getAssociatedObject(self, &NSColorPanelActivePickerKey);
    SEL colorSelector = NSSelectorFromString(@"setColor:");
    if ([activePicker respondsToSelector:colorSelector])
        ((void (*)(id, SEL, id))objc_msgSend)(activePicker, colorSelector, color);
    [NSColorWell colorPanelColorChanged:self];
    /*
     * Keep the deferred action as out-of-line state. Tahoe routes active
     * color-well edits through _forceSendAction:; those are committed by the
     * well itself rather than by each panel color update.
     */
    id target = _target;
    BOOL activeWellTarget = [target isKindOfClass:[NSColorWell class]] &&
        [(NSColorWell *)target isActive];
    if (activeWellTarget)
        return;

    if (self.continuous) {
        objc_setAssociatedObject(self, &NSColorPanelDeferredColorActionKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [self _forceSendAction:YES notification:NO firstResponder:YES];
    } else {
        objc_setAssociatedObject(self, &NSColorPanelDeferredColorActionKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

- (void)_forceSendAction:(BOOL)sendAction
            notification:(BOOL)sendNotification
          firstResponder:(BOOL)sendFirstResponder
{
    id target = _target;
    SEL action = _action;
    if (sendAction && target != nil && action != NULL) {
        void (*invoke)(id, SEL, id) = (void (*)(id, SEL, id))objc_msgSend;
        invoke(target, action, self);
    }
    if (sendNotification) {
        [[NSNotificationCenter defaultCenter]
            postNotificationName:NSColorPanelColorDidChangeNotification
                          object:self];
    }
    if (sendFirstResponder) {
        objc_setAssociatedObject(self, &NSColorPanelDeferredColorActionKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [self _sendActionAndNotification];
    }
}

- (void)_sendActionAndNotification
{
    NSNumber *deferred =
        objc_getAssociatedObject(self, &NSColorPanelDeferredColorActionKey);
    if (deferred.boolValue) {
        objc_setAssociatedObject(self, &NSColorPanelDeferredColorActionKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [self _forceSendAction:YES notification:NO firstResponder:NO];
    }
}
- (NSInteger)mode
{
    id value = objc_getAssociatedObject(self, &NSColorPanelModeKey);
    if (value != nil)
        return [value integerValue];
    NSInteger savedMode = [[NSUserDefaults standardUserDefaults]
        integerForKey:NSColorPanelSavedModeKey];
    return savedMode >= 0 && savedMode <= 7 ? savedMode : NSColorPanelDefaultMode;
}
- (void)setMode:(NSInteger)mode
{
    if (mode > 7)
        [[self class] warmupExternalColorPickersIfNecessary];
    BOOL requestedModeAvailable = NO;
    if (mode >= 0 && mode < (NSInteger)(sizeof(unsigned long long) * 8) &&
        (((unsigned long long)1 << (unsigned long long)mode) &
         (unsigned long long)self.colorMask) != 0) {
        requestedModeAvailable = mode <= 7;
        for (id picker in _customPickerList)
            if (NSColorPanelPickerMode(picker) == mode)
                requestedModeAvailable = YES;
    }
    /*
     * The built-in picker implementations occupy the Tahoe mode range 0–7.
     * A zero mask has no selectable picker; keep the public "none" value
     * rather than shifting by an invalid index or retaining an unavailable
     * picker.
     */
    if (!requestedModeAvailable) {
        mode = NSColorPanelModeNone;
        for (NSInteger candidate = 0; candidate <= 7; candidate++) {
            if (((unsigned long long)1 << (unsigned long long)candidate) &
                (unsigned long long)self.colorMask) {
                mode = candidate;
                break;
            }
        }
        if (mode == NSColorPanelModeNone) {
            for (id picker in _customPickerList) {
                NSInteger candidate = NSColorPanelPickerMode(picker);
                if (candidate >= 0 &&
                    candidate < (NSInteger)(sizeof(unsigned long long) * 8) &&
                    (((unsigned long long)1 << (unsigned long long)candidate) &
                     (unsigned long long)self.colorMask) != 0) {
                    mode = candidate;
                    break;
                }
            }
        }
    }
    objc_setAssociatedObject(self, &NSColorPanelModeKey, @(mode),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSColorPanelDefaultMode = mode;
    [[NSUserDefaults standardUserDefaults] setInteger:mode
                                               forKey:NSColorPanelSavedModeKey];
    id activePicker = objc_getAssociatedObject(self, &NSColorPanelActivePickerKey);
    NSArray *pickers = _customPickerList;
    id matchingPicker = nil;
    for (id picker in pickers) {
        NSInteger pickerMode = NSColorPanelPickerMode(picker);
        if (pickerMode == mode || NSColorPanelPickerSupportsMode(picker, mode)) {
            matchingPicker = picker;
            break;
        }
    }
    if (matchingPicker == nil) {
        for (id picker in objc_getAssociatedObject(self, &NSColorPanelBuiltinPickersKey)) {
            if (NSColorPanelPickerSupportsMode(picker, mode)) {
                matchingPicker = picker;
                break;
            }
        }
    }
    SEL modeChanged = NSSelectorFromString(@"setMode:");
    if (matchingPicker != nil && [matchingPicker respondsToSelector:modeChanged])
        ((void (*)(id, SEL, NSInteger))objc_msgSend)(matchingPicker, modeChanged, mode);
    if (matchingPicker != activePicker) {
        if (activePicker != nil) {
            id oldView = NSColorPanelProvideView(activePicker);
            if ([oldView isKindOfClass:[NSView class]] &&
                [(NSView *)oldView superview] == self.contentView)
                [(NSView *)oldView removeFromSuperview];
        }
        objc_setAssociatedObject(self, &NSColorPanelActivePickerKey,
                                 matchingPicker, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (matchingPicker != nil) {
            id view = NSColorPanelProvideView(matchingPicker);
            if ([view isKindOfClass:[NSView class]]) {
                _pickerView = view;
                self.contentView = view;
            }
        } else if (activePicker != nil) {
            _pickerView = [[PearsColorPanelPickerView alloc]
                initWithFrame:NSMakeRect(0, 0, 280, 190)];
            self.contentView = _pickerView;
        }
    }
    [_pickerView setFrame:self.contentView.bounds];
    [self pearsInstallAccessoryView];
    [_pickerView setNeedsDisplay:YES];
}
- (BOOL)showsAlpha { return _showsAlpha != 0; }
- (void)setShowsAlpha:(BOOL)value
{
    value = value != NO;
    if (_showsAlpha == value)
        return;
    _showsAlpha = value;
    if (!value && self.color.alphaComponent != 1.0)
        self.color = [NSColor colorWithCalibratedRed:self.color.redComponent
                                               green:self.color.greenComponent
                                                blue:self.color.blueComponent
                                               alpha:1.0];
    [_pickerView setNeedsDisplay:YES];
}
- (BOOL)isContinuous { return _continuous != 0; }
- (void)setContinuous:(BOOL)value { _continuous = value != NO; }
- (double)alpha { return self.color.alphaComponent; }
- (id)target { return _target; }
- (void)setTarget:(id)target { _target = target; }
- (SEL)action { return _action; }
- (void)setAction:(SEL)action { _action = action; }
- (NSView *)accessoryView { return _accessoryView; }
- (void)setAccessoryView:(NSView *)view
{
    if (_accessoryView == view)
        return;
    if ([(NSView *)_accessoryView superview] != nil)
        [(NSView *)_accessoryView removeFromSuperview];
    _accessoryView = view;
    [self pearsInstallAccessoryView];
}
- (void)pearsInstallAccessoryView
{
    NSView *view = (NSView *)_accessoryView;
    NSView *content = self.contentView;
    if (view == nil || content == nil || view.superview == content)
        return;
    if (view.superview != nil)
        [view removeFromSuperview];
    [content addSubview:view];
}
- (long long)colorMask
{
    NSNumber *mask = objc_getAssociatedObject(self, &NSColorPanelColorMaskKey);
    return mask == nil ? (long long)NSColorPanelDefaultPickerMask : mask.longLongValue;
}
- (id)setColorMask:(long long)mask
{
    if (mask < 0)
        mask = 0;
    objc_setAssociatedObject(self, &NSColorPanelColorMaskKey, @(mask),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [[NSUserDefaults standardUserDefaults] setInteger:mask
                                                forKey:@"NSColorPanelColorMask"];
    /*
     * Revalidate the selection immediately: Tahoe's picker change path
     * switches the active picker as part of setMode:, not on the next UI
     * interaction.
     */
    [self setMode:self.mode];
    [_pickerView setNeedsDisplay:YES];
    return self;
}
- (double)maximumLinearExposure { return _maximumLinearExposure; }
- (void)setMaximumLinearExposure:(double)value
{
    if (!isfinite(value) || value < 0.0)
        value = 0.0;
    _maximumLinearExposure = value;
}

- (void)attachColorList:(NSColorList *)colorList
{
    if (colorList == nil)
        return;
    if (_customPickerList == nil)
        _customPickerList = [[NSMutableArray alloc] init];
    if (![(NSMutableArray *)_customPickerList containsObject:colorList])
        [(NSMutableArray *)_customPickerList addObject:colorList];
    for (id picker in objc_getAssociatedObject(self, &NSColorPanelBuiltinPickersKey))
        [picker attachColorList:colorList];
    [_pickerView setNeedsDisplay:YES];
}

- (NSArray *)pearsAttachedColorLists
{
    return [_customPickerList copy] ?: @[];
}

- (void)detachColorList:(NSColorList *)colorList
{
    if (_customPickerList == nil)
        return;
    [(NSMutableArray *)_customPickerList removeObject:colorList];
    for (id picker in objc_getAssociatedObject(self, &NSColorPanelBuiltinPickersKey))
        [picker detachColorList:colorList];
    [_pickerView setNeedsDisplay:YES];
}

@end
