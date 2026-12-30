// SPDX-License-Identifier: MIT
#import <AppKit/NSControl.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSValue.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char PearsControlActionKey;
static char PearsControlStorageKey;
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
    _conFlags.enabled = enabled ? 1 : 0;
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
    if (_cell != nil && [_cell respondsToSelector:@selector(setStringValue:)]) {
        [_cell setStringValue:value ?: @""];
        return;
    }
    NSMutableDictionary *storage = PearsControlStorage(self, YES);
    if (value == nil)
        [storage removeObjectForKey:@"stringValue"];
    else
        storage[@"stringValue"] = [value copy];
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
    // The current event loop does not expose a tracking sequence, so dispatch
    // the control's normal action on the initial press.
    [self performClick:event];
}

- (BOOL)sendAction:(SEL)action to:(id)target
{
    // NSControl delegates dispatch to NSApplication so a nil target can be
    // resolved through the responder chain. This compact implementation does
    // not yet provide that application-level route; avoid messaging nil or an
    // object that cannot handle the selector.
    if (action == NULL || target == nil || ![target respondsToSelector:action])
        return NO;
    ((void (*)(id, SEL, id))objc_msgSend)(target, action, self);
    return YES;
}

@end
