// SPDX-License-Identifier: MIT
#import <AppKit/NSControl.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSCell.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSFormatter.h>
#import <Foundation/NSNull.h>
#import <AppKit/NSActionCell.h>
#import <AppKit/NSAccessibility.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <dlfcn.h>

@interface NSObject (PearsControlCellEditing)
- (void)selectWithFrame:(NSRect)frame inView:(id)view editor:(id)editor
               delegate:(id)delegate start:(NSInteger)start length:(NSInteger)length;
@end
@interface NSWindow (PearsControlEditor)
- (id)fieldEditor:(BOOL)create forObject:(id)object;
- (void)selectNextKeyView:(id)sender;
- (BOOL)makeFirstResponder:(id)responder;
- (void)endEditingFor:(id)object;
@end

@interface NSApplication (PearsControlActionDispatch)
- (BOOL)sendAction:(SEL)action to:(id)target from:(id)sender;
@end

static char PearsControlActionKey;
static char PearsControlStorageKey;
static char PearsControlContinuousKey;
static char PearsControlCellClassKey;
static char PearsControlEditingKey;
static char PearsControlEditingNotificationKey;
static char PearsControlDidBeginEditingKey;
static char PearsControlIgnoresMultiClickKey;
static NSString * const PearsControlValueChangedNotification =
    @"NSAccessibilityValueChangedNotification";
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

+ (Class)cellClass
{
    Class cellClass = objc_getAssociatedObject(self, &PearsControlCellClassKey);
    return cellClass ?: [NSActionCell class];
}

+ (void)setCellClass:(Class)cellClass
{
    if (cellClass != Nil && ![cellClass isSubclassOfClass:[NSCell class]])
        return;
    objc_setAssociatedObject(self, &PearsControlCellClassKey,
        cellClass == Nil ? nil : (id)cellClass, OBJC_ASSOCIATION_ASSIGN);
}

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
    if ([_cell respondsToSelector:@selector(setTag:)])
        [_cell setTag:tag];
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
    NSAccessibilityPostNotification(self, PearsControlValueChangedNotification);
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

- (BOOL)ignoresMultiClick
{
    return [objc_getAssociatedObject(self, &PearsControlIgnoresMultiClickKey) boolValue];
}

- (void)setIgnoresMultiClick:(BOOL)ignores
{
    objc_setAssociatedObject(self, &PearsControlIgnoresMultiClickKey, @(ignores),
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (id)cell
{
    if (_cell == nil) {
        Class cellClass = [[self class] cellClass];
        if (cellClass != Nil) {
            id newCell = [[cellClass alloc] initTextCell:@""];
            if (newCell == nil)
                newCell = [[cellClass alloc] init];
            if (newCell != nil)
                [self setCell:newCell];
        }
    }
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
    if ([_cell respondsToSelector:@selector(setTag:)] &&
        PearsControlStorage(self, NO)[@"tag"] != nil)
        [_cell setTag:self.tag];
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
    id editor = self.currentEditor;
    if (editor != nil && ![self textShouldEndEditing:editor])
        return;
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
    if ([_cell respondsToSelector:@selector(objectValue)])
        return [_cell objectValue];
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
    NSAccessibilityPostNotification(self, PearsControlValueChangedNotification);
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
        NSAccessibilityPostNotification(self, PearsControlValueChangedNotification);
        return;
    }
    [self setNeedsDisplay:YES];
    NSAccessibilityPostNotification(self, PearsControlValueChangedNotification);
}

- (void)textDidBeginEditing:(id)notification
{
    if (objc_getAssociatedObject(self, &PearsControlEditingNotificationKey) == nil)
        return;
    if ([objc_getAssociatedObject(self, &PearsControlDidBeginEditingKey) boolValue])
        return;
    objc_setAssociatedObject(self, &PearsControlDidBeginEditingKey, @YES,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self postControlTextNotification:@"NSControlTextDidBeginEditingNotification"
                             source:notification];
}
- (void)textDidChange:(id)notification
{
    [self setNeedsDisplay:YES];
    [self postControlTextNotification:@"NSControlTextDidChangeNotification"
                             source:notification];
}
- (void)textDidEndEditing:(id)notification
{
    id editor = self.currentEditor;
    if (editor != nil && ![self textShouldEndEditing:editor])
        return;
    if (editor != nil && [_cell respondsToSelector:@selector(endEditing:)])
        [_cell endEditing:editor];
    if (editor != nil && [editor respondsToSelector:@selector(setDelegate:)])
        [editor setDelegate:nil];
    [self postControlTextNotification:@"NSControlTextDidEndEditingNotification"
                             source:notification];
    objc_setAssociatedObject(self, &PearsControlEditingKey, nil,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)postControlTextNotification:(NSString *)name source:(id)source
{
    NSDictionary *userInfo = [source respondsToSelector:@selector(userInfo)] ?
        [source userInfo] : nil;
    NSNotification *notification = [NSNotification notificationWithName:name
        object:self userInfo:userInfo];
    id delegate = [self respondsToSelector:@selector(delegate)] ?
        ((id (*)(id, SEL))objc_msgSend)(self, @selector(delegate)) : nil;
    SEL callback = NSSelectorFromString(
        [name isEqualToString:@"NSControlTextDidBeginEditingNotification"] ?
        @"controlTextDidBeginEditing:" :
        ([name isEqualToString:@"NSControlTextDidChangeNotification"] ?
         @"controlTextDidChange:" : @"controlTextDidEndEditing:"));
    if ([delegate respondsToSelector:callback])
        ((void (*)(id, SEL, id))objc_msgSend)(delegate, callback, notification);
    [[NSNotificationCenter defaultCenter] postNotification:notification];
}

- (BOOL)textShouldBeginEditing:(id)editor
{
    if (!self.isEnabled || self.hiddenOrHasHiddenAncestor) return NO;
    id delegate = [self respondsToSelector:@selector(delegate)] ?
        ((id (*)(id, SEL))objc_msgSend)(self, @selector(delegate)) : nil;
    SEL selector = @selector(control:textShouldBeginEditing:);
    return ![delegate respondsToSelector:selector] ||
        ((BOOL (*)(id, SEL, id, id))objc_msgSend)(delegate, selector, self, editor);
}

- (BOOL)textShouldEndEditing:(id)editor
{
    id delegate = [self respondsToSelector:@selector(delegate)] ?
        ((id (*)(id, SEL))objc_msgSend)(self, @selector(delegate)) : nil;
    SEL delegateSelector = @selector(control:textShouldEndEditing:);
    if ([delegate respondsToSelector:delegateSelector] &&
        !((BOOL (*)(id, SEL, id, id))objc_msgSend)(delegate, delegateSelector,
                                                   self, editor))
        return NO;
    id formatter = self.formatter;
    if (formatter != nil) {
        NSString *string = [editor respondsToSelector:@selector(string)] ?
            [editor string] : self.stringValue;
        id object = nil;
        NSString *error = nil;
        if (![formatter getObjectValue:&object forString:string ?: @""
                      errorDescription:&error]) {
            SEL failure = @selector(control:didFailToFormatString:errorDescription:);
            if ([delegate respondsToSelector:failure])
                ((void (*)(id, SEL, id, id, id))objc_msgSend)(
                    delegate, failure, self, string ?: @"",
                    error ?: @"The field value could not be formatted.");
            return NO;
        }
        if (object != nil)
            self.objectValue = object;
    }
    if ([delegate respondsToSelector:@selector(control:isValidObject:)]) {
        SEL selector = @selector(control:isValidObject:);
        if (!((BOOL (*)(id, SEL, id, id))objc_msgSend)(delegate, selector,
                                                        self, self.objectValue)) {
            SEL failure = @selector(control:didFailToFormatString:errorDescription:);
            if ([delegate respondsToSelector:failure])
                ((void (*)(id, SEL, id, id, id))objc_msgSend)(
                    delegate, failure, self, self.stringValue,
                    @"The field value is invalid.");
            return NO;
        }
    }
    return YES;
}

- (BOOL)textView:(id)view shouldChangeTextInRange:(NSRange)range
 replacementString:(NSString *)replacement
{
    (void)view;
    (void)range;
    (void)replacement;
    return self.isEnabled && !self.hiddenOrHasHiddenAncestor;
}

- (void)textView:(id)view doCommandBySelector:(SEL)selector
{
    id delegate = [self respondsToSelector:@selector(delegate)] ?
        ((id (*)(id, SEL))objc_msgSend)(self, @selector(delegate)) : nil;
    SEL callback = @selector(control:textView:doCommandBySelector:);
    if ([delegate respondsToSelector:callback]) {
        (void)((BOOL (*)(id, SEL, id, id, SEL))objc_msgSend)(
            delegate, callback, self, view, selector);
        return;
    }
    if (selector == @selector(insertNewline:)) {
        [self endEditing:self.currentEditor];
        return;
    }
    if (selector == @selector(cancelOperation:))
        (void)[self abortEditing];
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
    if (!self.isEnabled) return;
    if ([_cell respondsToSelector:@selector(setHighlighted:)])
        [_cell setHighlighted:YES];
    if ([_cell respondsToSelector:@selector(sendAction)] &&
        [_cell respondsToSelector:@selector(action)]) {
        if ([_cell action] != NULL)
            (void)[_cell sendAction];
        else
            (void)[self sendAction:self.action to:self.target];
    } else {
        (void)[self sendAction:self.action to:self.target];
    }
    if ([_cell respondsToSelector:@selector(setHighlighted:)])
        [_cell setHighlighted:NO];
    [self setNeedsDisplay:YES];
}

- (void)calcSize
{
    id cell = self.cell;
    if (cell == nil) return;
    NSSize size = [cell respondsToSelector:@selector(cellSize)] ?
        [cell cellSize] : NSZeroSize;
    NSRect frame = self.frame;
    frame.size = size;
    [self setFrame:frame];
    _conFlags.calcSize = 0;
}

- (void)sizeToFit { [self calcSize]; }
- (void)resetCursorRects { [super resetCursorRects]; }
- (id)selectedCell { return _cell; }
- (NSInteger)selectedTag
{
    return [_cell respondsToSelector:@selector(tag)] ? [_cell tag] : -1;
}
- (BOOL)acceptsFirstResponder
{
    if (!self.isEnabled) return NO;
    if ([_cell respondsToSelector:@selector(refusesFirstResponder)] &&
        [_cell refusesFirstResponder]) return NO;
    return YES;
}
- (BOOL)becomeFirstResponder
{
    BOOL wasFocused = [self isAccessibilityFocused];
    BOOL became = [super becomeFirstResponder];
    if (became && [_cell respondsToSelector:@selector(setShowsFirstResponder:)]) {
        [_cell setShowsFirstResponder:YES];
        [self setNeedsDisplay:YES];
    }
    if (became && !wasFocused)
        NSAccessibilityPostNotification(self,
            NSAccessibilityFocusedUIElementChangedNotification);
    return became;
}
- (BOOL)resignFirstResponder
{
    if (self.currentEditor != nil && ![self textShouldEndEditing:self.currentEditor])
        return NO;
    BOOL resigned = [super resignFirstResponder];
    if (resigned && [_cell respondsToSelector:@selector(setShowsFirstResponder:)]) {
        [_cell setShowsFirstResponder:NO];
        [self setNeedsDisplay:YES];
    }
    if (resigned)
        NSAccessibilityPostNotification(self,
            NSAccessibilityFocusedUIElementChangedNotification);
    return resigned;
}
- (void)keyDown:(id)event
{
    unsigned short keyCode = [event respondsToSelector:@selector(keyCode)] ?
        [event keyCode] : 0;
    if (keyCode == 49 || keyCode == 36 || keyCode == 76) {
        [self performClick:event];
        return;
    }
    if (keyCode == 48) {
        [self.window selectNextKeyView:self];
        return;
    }
    if ([_cell respondsToSelector:@selector(keyDown:inRect:ofView:)] &&
        [_cell keyDown:event inRect:self.bounds ofView:self]) return;
    [super keyDown:event];
}
- (id)currentEditor
{
    id editor = objc_getAssociatedObject(self, &PearsControlEditingKey);
    if (editor == nil && self.window != nil) {
        id firstResponder = self.window.firstResponder;
        if (firstResponder != self &&
            [firstResponder respondsToSelector:@selector(delegate)] &&
            ((id (*)(id, SEL))objc_msgSend)(firstResponder,
                @selector(delegate)) == self)
            editor = firstResponder;
    }
    return editor;
}
- (BOOL)abortEditing
{
    id editor = self.currentEditor;
    if (editor == nil) return YES;
    NSDictionary *editing = objc_getAssociatedObject(self, &PearsControlEditingNotificationKey);
    id originalValue = editing[@"originalValue"];
    id originalObject = editing[@"originalObject"];
    if ([_cell respondsToSelector:@selector(setObjectValue:)])
        [_cell setObjectValue:originalObject == [NSNull null] ? nil : originalObject];
    if ([editor respondsToSelector:@selector(setString:)] &&
        [originalValue isKindOfClass:[NSString class]])
        [editor setString:originalValue];
    if ([editor respondsToSelector:@selector(setSelectedRange:)] &&
        editing[@"selectedRange"] != nil)
        ((void (*)(id, SEL, NSRange))objc_msgSend)(editor,
            @selector(setSelectedRange:), [editing[@"selectedRange"] rangeValue]);
    if ([editor respondsToSelector:@selector(setDelegate:)])
        [editor setDelegate:nil];
    objc_setAssociatedObject(self, &PearsControlEditingKey, nil,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsControlEditingNotificationKey, nil,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsControlDidBeginEditingKey, nil,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if ([self.window respondsToSelector:@selector(makeFirstResponder:)])
        [self.window makeFirstResponder:self];
    [self postControlTextNotification:@"NSControlTextDidEndEditingNotification"
                             source:nil];
    return YES;
}
- (void)selectText:(id)sender
{
    (void)sender;
    if (!self.isEnabled || self.hiddenOrHasHiddenAncestor) return;
    if (_cell == nil) (void)self.cell;
    if (_cell == nil) return;
    id editor = self.currentEditor;
    if (editor == nil && [self.window respondsToSelector:@selector(fieldEditor:forObject:)])
        editor = [self.window fieldEditor:YES forObject:self];
    if (editor == nil) return;
    if (![self textShouldBeginEditing:editor]) return;
    id selectedRange = nil;
    if ([editor respondsToSelector:@selector(selectedRange)]) {
        NSRange range = ((NSRange (*)(id, SEL))objc_msgSend)(editor,
            @selector(selectedRange));
        selectedRange = [NSValue valueWithRange:range];
    }
    NSDictionary *editing = @{
        @"originalValue": self.stringValue ?: @"",
        @"originalObject": self.objectValue ?: (id)[NSNull null],
        @"selectedRange": selectedRange ?: [NSValue valueWithRange:NSMakeRange(0, 0)]
    };
    objc_setAssociatedObject(self, &PearsControlEditingNotificationKey, editing,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsControlDidBeginEditingKey, nil,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsControlEditingKey, editor,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if ([editor respondsToSelector:@selector(setDelegate:)])
        [editor setDelegate:self];
    if ([_cell respondsToSelector:@selector(selectWithFrame:inView:editor:delegate:start:length:)])
        [_cell selectWithFrame:self.bounds inView:self editor:editor delegate:self
            start:0 length:(NSInteger)self.stringValue.length];
    [self textDidBeginEditing:nil];
}
- (void)endEditing:(id)editor
{
    if (editor != nil && ![self textShouldEndEditing:editor]) return;
    if ([_cell respondsToSelector:@selector(endEditing:)]) [_cell endEditing:editor];
    if ([editor respondsToSelector:@selector(setDelegate:)]) [editor setDelegate:nil];
    if (editor == self.currentEditor)
        objc_setAssociatedObject(self, &PearsControlEditingKey, nil,
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsControlEditingNotificationKey, nil,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsControlDidBeginEditingKey, nil,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self textDidEndEditing:nil];
}

- (NSString *)accessibilityTitle
{
    if ([_cell respondsToSelector:@selector(accessibilityTitle)])
        return [_cell accessibilityTitle] ?: self.stringValue;
    return self.stringValue;
}

- (id)accessibilityValue
{
    id editor = self.currentEditor;
    if (editor != nil && [editor respondsToSelector:@selector(string)])
        return [editor string];
    if (_cell != nil && [_cell respondsToSelector:@selector(accessibilityValue)])
        return [_cell accessibilityValue];
    return self.objectValue;
}

- (id)accessibilityRole
{
    // NSCell's role describes the implementation object, not the public
    // control. Subclasses that implement a semantic role keep that override.
    return NSAccessibilityGroupRole;
}

- (BOOL)isAccessibilityElement
{
    return YES;
}
- (NSArray *)accessibilityChildren { return @[]; }
- (NSArray *)accessibilitySelectedChildren { return @[]; }
- (BOOL)isAccessibilityEnabled
{
    return self.isEnabled && !self.hiddenOrHasHiddenAncestor;
}
- (BOOL)isAccessibilityFocused
{
    return self.window != nil && self.window.firstResponder == self;
}
- (id)accessibilityHelp { return self.toolTip; }
- (BOOL)accessibilityPerformPress
{
    if (!self.isAccessibilityEnabled || ![self respondsToSelector:@selector(performClick:)])
        return NO;
    [self performClick:nil];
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
    if (!self.isEnabled || self.hiddenOrHasHiddenAncestor)
        return;
    if (self.ignoresMultiClick && [event respondsToSelector:@selector(clickCount)] &&
        [event clickCount] > 1)
        return;
    if (_cell == nil)
        (void)self.cell;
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
