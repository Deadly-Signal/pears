// SPDX-License-Identifier: MIT
#import <AppKit/NSControl.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSCell.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSAttributedString.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <dlfcn.h>

@interface NSApplication (PearsControlActionDispatch)
- (BOOL)sendAction:(SEL)action to:(id)target from:(id)sender;
@end

static char PearsControlActionKey;
static char PearsControlStorageKey;
static char PearsControlContinuousKey;
static NSMapTable *PearsControlTargets;

static NSMapTable *PearsControlTargetMap(void)
{
    @synchronized ([NSControl class]) {
        if (PearsControlTargets == nil)
            PearsControlTargets = [NSMapTable weakToWeakObjectsMapTable];
        return PearsControlTargets;
    }
}

static NSMutableDictionary *PearsControlStorage(NSControl *control, BOOL create)
{
    NSMutableDictionary *storage = objc_getAssociatedObject(control, &PearsControlStorageKey);
    if (storage == nil && create) {
        storage = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(control, &PearsControlStorageKey, storage,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return storage;
}

@implementation NSControl

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil)
        _conFlags.enabled = 1;
    return self;
}

- (id)target
{
    @synchronized ([NSControl class]) {
        return [PearsControlTargetMap() objectForKey:self];
    }
}

- (void)setTarget:(id)target
{
    @synchronized ([NSControl class]) {
        NSMapTable *targets = PearsControlTargetMap();
        if (target == nil)
            [targets removeObjectForKey:self];
        else
            [targets setObject:target forKey:self];
    }
    if ([_cell respondsToSelector:@selector(setTarget:)])
        [_cell setTarget:target];
}

- (SEL)action
{
    NSValue *value = objc_getAssociatedObject(self, &PearsControlActionKey);
    return value == nil ? NULL : (SEL)[value pointerValue];
}

- (void)setAction:(SEL)action
{
    NSValue *value = action == NULL ? nil :
        [NSValue valueWithPointer:(const void *)action];
    objc_setAssociatedObject(self, &PearsControlActionKey, value,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if ([_cell respondsToSelector:@selector(setAction:)])
        [_cell setAction:action];
}

- (NSInteger)tag
{
    return [PearsControlStorage(self, NO)[@"tag"] integerValue];
}

- (void)setTag:(NSInteger)tag
{
    PearsControlStorage(self, YES)[@"tag"] = @(tag);
}

- (BOOL)isEnabled
{
    return _conFlags.enabled != 0;
}

- (void)setEnabled:(BOOL)enabled
{
    BOOL newValue = enabled ? YES : NO;
    BOOL oldValue = _conFlags.enabled != 0;
    if (oldValue == newValue)
        return;

    _conFlags.enabled = newValue ? 1 : 0;
    if (_cell != nil && [_cell respondsToSelector:@selector(setEnabled:)])
        [_cell setEnabled:newValue];
    [self setNeedsDisplay:YES];
}

- (BOOL)isContinuous
{
    id value = objc_getAssociatedObject(self, &PearsControlContinuousKey);
    return value == nil ? YES : [value boolValue];
}

- (void)setContinuous:(BOOL)continuous
{
    objc_setAssociatedObject(self, &PearsControlContinuousKey, @(continuous),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if ([_cell respondsToSelector:@selector(setContinuous:)])
        [_cell setContinuous:continuous];
}

- (id)cell
{
    return _cell;
}

- (void)setCell:(id)cell
{
    if (_cell == cell)
        return;
    id previous = _cell;
    if ([previous respondsToSelector:@selector(setControlView:)])
        [previous setControlView:nil];
    _cell = cell;
    if ([_cell respondsToSelector:@selector(setControlView:)])
        [_cell setControlView:self];
    if ([_cell respondsToSelector:@selector(setEnabled:)])
        [_cell setEnabled:self.isEnabled];
    if ([_cell respondsToSelector:@selector(setContinuous:)])
        [_cell setContinuous:self.isContinuous];
    if ([_cell respondsToSelector:@selector(setStringValue:)] &&
        [PearsControlStorage(self, NO) objectForKey:@"stringValue"] != nil)
        [_cell setStringValue:[PearsControlStorage(self, NO) objectForKey:@"stringValue"]];
    if ([_cell respondsToSelector:@selector(setObjectValue:)] &&
        [PearsControlStorage(self, NO) objectForKey:@"objectValue"] != nil)
        [_cell setObjectValue:[PearsControlStorage(self, NO) objectForKey:@"objectValue"]];
    if ([_cell respondsToSelector:@selector(setTarget:)])
        [_cell setTarget:self.target];
    if ([_cell respondsToSelector:@selector(setAction:)])
        [_cell setAction:self.action];
    if ([_cell respondsToSelector:@selector(setFormatter:)] &&
        PearsControlStorage(self, NO)[@"formatter"] != nil)
        [_cell setFormatter:PearsControlStorage(self, NO)[@"formatter"]];
    if ([_cell respondsToSelector:@selector(setFont:)] &&
        PearsControlStorage(self, NO)[@"font"] != nil)
        [_cell setFont:PearsControlStorage(self, NO)[@"font"]];
    if ([_cell respondsToSelector:@selector(setAlignment:)] &&
        PearsControlStorage(self, NO)[@"alignment"] != nil)
        [_cell setAlignment:[PearsControlStorage(self, NO)[@"alignment"] longLongValue]];
    [self setNeedsDisplay:YES];
    [self invalidateIntrinsicContentSize];
}

- (NSAttributedString *)attributedStringValue
{
    if ([_cell respondsToSelector:@selector(attributedStringValue)])
        return [_cell attributedStringValue];
    return [[NSAttributedString alloc] initWithString:self.stringValue ?: @""];
}

- (void)setAttributedStringValue:(NSAttributedString *)value
{
    if ([_cell respondsToSelector:@selector(setAttributedStringValue:)]) {
        [_cell setAttributedStringValue:value];
        [self setNeedsDisplay:YES];
    } else {
        self.stringValue = value.string ?: @"";
    }
}

- (NSFormatter *)formatter
{
    if ([_cell respondsToSelector:@selector(formatter)])
        return [_cell formatter];
    return PearsControlStorage(self, NO)[@"formatter"];
}

- (void)setFormatter:(NSFormatter *)formatter
{
    NSMutableDictionary *storage = PearsControlStorage(self, YES);
    if (formatter == nil)
        [storage removeObjectForKey:@"formatter"];
    else
        storage[@"formatter"] = formatter;
    if ([_cell respondsToSelector:@selector(setFormatter:)])
        [_cell setFormatter:formatter];
}

- (NSFont *)font
{
    if ([_cell respondsToSelector:@selector(font)])
        return [_cell font];
    return PearsControlStorage(self, NO)[@"font"];
}

- (void)setFont:(NSFont *)font
{
    NSMutableDictionary *storage = PearsControlStorage(self, YES);
    if (font == nil)
        [storage removeObjectForKey:@"font"];
    else
        storage[@"font"] = font;
    if ([_cell respondsToSelector:@selector(setFont:)])
        [_cell setFont:font];
    [self setNeedsDisplay:YES];
    [self invalidateIntrinsicContentSize];
}

- (long long)alignment
{
    if ([_cell respondsToSelector:@selector(alignment)])
        return [_cell alignment];
    return [PearsControlStorage(self, NO)[@"alignment"] longLongValue];
}

- (void)setAlignment:(long long)alignment
{
    PearsControlStorage(self, YES)[@"alignment"] = @(alignment);
    if ([_cell respondsToSelector:@selector(setAlignment:)])
        [_cell setAlignment:alignment];
    [self setNeedsDisplay:YES];
}

- (void)validateEditing
{
    if ([_cell respondsToSelector:@selector(validateEditing)])
        [_cell validateEditing];
}

- (void)updateCell:(id)cell
{
    id current = cell ?: _cell;
    if (current == nil)
        return;
    if ([current respondsToSelector:@selector(setEnabled:)])
        [current setEnabled:self.isEnabled];
    if ([current respondsToSelector:@selector(setControlView:)])
        [current setControlView:self];
    [self setNeedsDisplay:YES];
}

- (id)objectValue
{
    return PearsControlStorage(self, NO)[@"objectValue"];
}

- (void)setObjectValue:(id)value
{
    NSMutableDictionary *storage = PearsControlStorage(self, YES);
    if (value == nil)
        [storage removeObjectForKey:@"objectValue"];
    else
        storage[@"objectValue"] = [value copy];
    if ([_cell respondsToSelector:@selector(setObjectValue:)])
        [_cell setObjectValue:value];
    [self setNeedsDisplay:YES];
}

- (NSString *)stringValue
{
    if (_cell != nil && [_cell respondsToSelector:@selector(stringValue)])
        return [_cell stringValue] ?: @"";
    NSString *value = PearsControlStorage(self, NO)[@"stringValue"];
    return value ?: @"";
}

- (void)setStringValue:(NSString *)value
{
    NSMutableDictionary *storage = PearsControlStorage(self, YES);
    if (value == nil)
        [storage removeObjectForKey:@"stringValue"];
    else
        storage[@"stringValue"] = [value copy];
    if (_cell != nil && [_cell respondsToSelector:@selector(setStringValue:)]) {
        [_cell setStringValue:value ?: @""];
        [self setNeedsDisplay:YES];
        return;
    }
    [self setNeedsDisplay:YES];
}

- (double)doubleValue
{
    return _cell != nil && [_cell respondsToSelector:@selector(doubleValue)]
        ? [_cell doubleValue] : [self.stringValue doubleValue];
}

- (void)setDoubleValue:(double)value
{
    if (_cell != nil && [_cell respondsToSelector:@selector(setDoubleValue:)])
        [_cell setDoubleValue:value];
    else
        self.stringValue = [@(value) stringValue];
}

- (float)floatValue
{
    return _cell != nil && [_cell respondsToSelector:@selector(floatValue)]
        ? [_cell floatValue] : self.doubleValue;
}

- (void)setFloatValue:(float)value
{
    if (_cell != nil && [_cell respondsToSelector:@selector(setFloatValue:)])
        [_cell setFloatValue:value];
    else
        [self setDoubleValue:value];
}

- (NSInteger)integerValue
{
    return _cell != nil && [_cell respondsToSelector:@selector(integerValue)]
        ? [_cell integerValue] : self.stringValue.integerValue;
}

- (void)setIntegerValue:(NSInteger)value
{
    if (_cell != nil && [_cell respondsToSelector:@selector(setIntegerValue:)])
        [_cell setIntegerValue:value];
    else
        self.stringValue = [@(value) stringValue];
}

- (int)intValue
{
    return _cell != nil && [_cell respondsToSelector:@selector(intValue)]
        ? [_cell intValue] : (int)self.integerValue;
}

- (void)setIntValue:(int)value
{
    if (_cell != nil && [_cell respondsToSelector:@selector(setIntValue:)])
        [_cell setIntValue:value];
    else
        [self setIntegerValue:value];
}

- (void)performClick:(id)sender
{
    (void)sender;
    if (self.isEnabled)
        (void)[self sendAction:self.action to:self.target];
}

- (NSString *)accessibilityTitle
{
    if ([_cell respondsToSelector:@selector(accessibilityTitle)])
        return [_cell accessibilityTitle] ?: self.stringValue;
    return self.stringValue;
}

- (id)accessibilityValue
{
    if (_cell != nil && [_cell respondsToSelector:@selector(accessibilityValue)])
        return [_cell accessibilityValue];
    return self.objectValue;
}

- (id)accessibilityRole
{
    if ([_cell respondsToSelector:@selector(accessibilityRole)])
        return [_cell accessibilityRole];
    return @"AXGroup";
}

- (BOOL)isAccessibilityElement
{
    return YES;
}

- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    if ([NSGraphicsContext currentContext].CGContext == NULL)
        return;

    NSRect bounds = self.bounds;
    BOOL paintsBackground = YES;
    id backgroundColor = nil;
    SEL drawsBackgroundSelector = @selector(drawsBackground);
    if ([self respondsToSelector:drawsBackgroundSelector]) {
        BOOL (*getDrawsBackground)(id, SEL) =
            (BOOL (*)(id, SEL))objc_msgSend;
        paintsBackground = getDrawsBackground(self, drawsBackgroundSelector);
        SEL backgroundColorSelector = @selector(backgroundColor);
        if ([self respondsToSelector:backgroundColorSelector]) {
            id (*getBackgroundColor)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
            backgroundColor = getBackgroundColor(self, backgroundColorSelector);
        }
    }
    if (paintsBackground) {
        if ([backgroundColor respondsToSelector:@selector(setFill)])
            [backgroundColor setFill];
        else
            [[NSColor controlBackgroundColor] setFill];
        NSRectFill(bounds);
    }

    SEL borderedSelector = @selector(isBordered);
    if ([self respondsToSelector:borderedSelector]) {
        BOOL (*getBordered)(id, SEL) = (BOOL (*)(id, SEL))objc_msgSend;
        if (getBordered(self, borderedSelector)) {
            [[NSColor grayColor] setStroke];
            NSFrameRect(bounds);
        }
    }
}

- (void)mouseDown:(id)event
{
    if (!self.isEnabled)
        return;
    if (_cell != nil && [_cell respondsToSelector:@selector(trackMouse:inRect:ofView:untilMouseUp:)]) {
        (void)[_cell trackMouse:event inRect:self.bounds ofView:self untilMouseUp:YES];
        return;
    }
    [self performClick:event];
}

- (BOOL)sendAction:(SEL)action to:(id)target
{
    if (action == NULL)
        return NO;

    // An explicit target is authoritative: do not silently redirect an invalid
    // action to another responder. A nil target follows the responder chain.
    if (target != nil) {
        if (![target respondsToSelector:action])
            return NO;
        ((void (*)(id, SEL, id))objc_msgSend)(target, action, self);
        return YES;
    }

    NSApplication *application = NSApp;
    if (application != nil &&
        [application respondsToSelector:@selector(sendAction:to:from:)])
        return [application sendAction:action to:nil from:self];

    BOOL handled = [self tryToPerform:action with:self];
    if (!handled) {
        void (*beep)(void) = (void (*)(void))dlsym(RTLD_DEFAULT, "NSBeep");
        if (beep != NULL)
            beep();
    }
    return handled;
}

@end
