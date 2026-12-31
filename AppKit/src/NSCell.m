// SPDX-License-Identifier: MIT
#import <AppKit/NSCell.h>
#import <AppKit/NSControl.h>
#import <AppKit/NSImage.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSFormatter.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSAccessibility.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSFont.h>
#import <AppKit/NSAccessibility.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSDictionary.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <CoreText/CoreText.h>
#import <math.h>

@protocol PearsNSCellPointConversion
- (NSPoint)convertPoint:(NSPoint)point fromView:(id)view;
@end

@protocol PearsNSCellActionDispatch
- (BOOL)sendAction;
- (void)getPeriodicDelay:(float *)delay interval:(float *)interval;
@end

@protocol PearsNSCellFocusWindow
- (id)firstResponder;
@end

static char PearsNSCellAuxiliaryKey;

@interface PearsNSCellWeakTarget : NSObject
@property (nonatomic, weak) id value;
@end
@implementation PearsNSCellWeakTarget
@end

static NSMutableDictionary *PearsNSCellAuxiliary(NSCell *cell, BOOL create)
{
    NSMutableDictionary *values = objc_getAssociatedObject(cell, &PearsNSCellAuxiliaryKey);
    if (values == nil && create) {
        values = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(cell, &PearsNSCellAuxiliaryKey, values,
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return values;
}

@implementation NSCell

- (instancetype)initTextCell:(NSString *)string
{
    self = [super init];
    if (self != nil) {
        _contents = [string isKindOfClass:[NSString class]] ? [string copy] : @"";
        _cFlags.disabled = 0;
        _cFlags.selectable = 1;
    }
    return self;
}

- (id)objectValue { return _contents; }
- (void)setObjectValue:(id)value
{
    // NSCell accepts arbitrary objects; keep the object identity/type intact.
    // stringValue is the textual projection used by text-oriented callers.
    // Do not use pointer identity as a no-op test: callers may mutate a
    // mutable value in place and then set it again to commit the new value.
    _contents = [value copy];
    _cFlags.invalidObjectValue = 0;
    _cFlags.hasInvalidObject = 0;
    _cachedAttributedStringValue = nil;
    _cachedAttributedStringGeneration = 0;
    [_controlView setNeedsDisplay:YES];
    if (_controlView != nil)
        NSAccessibilityPostNotification(_controlView,
            @"NSAccessibilityValueChangedNotification");
}
- (NSString *)stringValue
{
    if (_contents == nil) return @"";
    if ([_contents isKindOfClass:[NSString class]]) return _contents;
    if (_formatter != nil) {
        NSString *formatted = [_formatter stringForObjectValue:_contents];
        if ([formatted isKindOfClass:[NSString class]]) return formatted;
    }
    if ([_contents respondsToSelector:@selector(stringValue)]) {
        id value = [_contents stringValue];
        if ([value isKindOfClass:[NSString class]]) return value;
    }
    return [_contents description] ?: @"";
}
- (NSAttributedString *)attributedStringValue
{
    if (_cachedAttributedStringValue != nil) return _cachedAttributedStringValue;
    return [[NSAttributedString alloc] initWithString:self.stringValue ?: @""];
}
- (void)setAttributedStringValue:(NSAttributedString *)value
{
    if (value != nil && ![value isKindOfClass:[NSAttributedString class]]) return;
    _cachedAttributedStringValue = [value copy];
    _cachedAttributedStringGeneration = 0;
    _contents = [[value string] copy] ?: @"";
    _cFlags.invalidObjectValue = 0;
    _cFlags.hasInvalidObject = 0;
    [_controlView setNeedsDisplay:YES];
    if (_controlView != nil)
        NSAccessibilityPostNotification(_controlView,
            @"NSAccessibilityValueChangedNotification");
}
- (NSFormatter *)formatter { return _formatter; }
- (void)setFormatter:(NSFormatter *)formatter
{
    if (formatter != nil && ![formatter isKindOfClass:[NSFormatter class]]) return;
    _formatter = formatter;
    _cachedAttributedStringValue = nil;
    _cachedAttributedStringGeneration = 0;
}
- (void)setStringValue:(NSString *)value
{
    _contents = [value isKindOfClass:[NSString class]] ? [value copy] : @"";
    _cFlags.invalidObjectValue = 0;
    _cFlags.hasInvalidObject = 0;
    _cachedAttributedStringValue = nil;
    _cachedAttributedStringGeneration = 0;
    [_controlView setNeedsDisplay:YES];
    if (_controlView != nil)
        NSAccessibilityPostNotification(_controlView,
            @"NSAccessibilityValueChangedNotification");
}
- (BOOL)hasValidObjectValue
{
    return !_cFlags.invalidObjectValue;
}
- (int)intValue
{
    if ([_contents respondsToSelector:@selector(intValue)]) {
        return (int)[_contents intValue];
    }
    return (int)[self.stringValue intValue];
}
- (void)setIntValue:(int)value
{
    _contents = @(value);
    _cFlags.invalidObjectValue = 0;
    _cFlags.hasInvalidObject = 0;
    _cachedAttributedStringValue = nil;
    _cachedAttributedStringGeneration = 0;
}
- (NSInteger)integerValue
{
    if ([_contents respondsToSelector:@selector(integerValue)]) {
        return (NSInteger)[_contents integerValue];
    }
    return (NSInteger)[self.stringValue integerValue];
}
- (void)setIntegerValue:(NSInteger)value
{
    _contents = @(value);
    _cFlags.invalidObjectValue = 0;
    _cFlags.hasInvalidObject = 0;
    _cachedAttributedStringValue = nil;
    _cachedAttributedStringGeneration = 0;
}
- (float)floatValue
{
    if ([_contents respondsToSelector:@selector(floatValue)]) {
        return (float)[_contents floatValue];
    }
    return [self.stringValue floatValue];
}
- (void)setFloatValue:(float)value
{
    [self setDoubleValue:(double)value];
}
- (double)doubleValue
{
    if ([_contents respondsToSelector:@selector(doubleValue)]) {
        return (double)[_contents doubleValue];
    }
    return [self.stringValue doubleValue];
}
- (void)setDoubleValue:(double)value
{
    _contents = @(value);
    _cFlags.invalidObjectValue = 0;
    _cFlags.hasInvalidObject = 0;
    _cachedAttributedStringValue = nil;
    _cachedAttributedStringGeneration = 0;
}
- (NSString *)title { return [self stringValue]; }
- (void)setTitle:(NSString *)value { [self setStringValue:value]; }
- (BOOL)isEnabled { return !_cFlags.disabled; }
- (void)setEnabled:(BOOL)value
{
    _cFlags.disabled = !value;
    [_controlView setNeedsDisplay:YES];
}
- (BOOL)isEditable { return _cFlags.editable; }
- (void)setEditable:(BOOL)value { _cFlags.editable = value != NO; }
- (BOOL)isSelectable { return _cFlags.selectable; }
- (void)setSelectable:(BOOL)value { _cFlags.selectable = value != NO; }
- (BOOL)isContinuous { return _cFlags.continuous; }
- (void)setContinuous:(BOOL)value { _cFlags.continuous = value != NO; }
- (long long)state
{
    if (_cFlags.inMixedState) return -1;
    return _cFlags.state ? 1 : 0;
}
- (BOOL)allowsMixedState { return _cFlags.allowsMixedState; }
- (void)setAllowsMixedState:(BOOL)value
{
    _cFlags.allowsMixedState = value != NO;
    if (!_cFlags.allowsMixedState && _cFlags.inMixedState)
        [self setState:0];
}
- (void)setState:(long long)value
{
    // NSCell's public state domain is off/on/mixed; preserve the last bit
    // only for the two non-zero states, and don't implicitly opt into mixed.
    if (value < -1) value = -1;
    if (value > 1) value = 1;
    _cFlags.inMixedState = value == -1;
    _cFlags.state = value != 0;
    if (_controlView != nil)
        NSAccessibilityPostNotification(_controlView,
            @"NSAccessibilityValueChangedNotification");
}
- (BOOL)isHighlighted { return _cFlags.highlighted; }
- (void)setHighlighted:(BOOL)value
{
    _cFlags.highlighted = value != NO;
    [_controlView setNeedsDisplay:YES];
}
- (NSControl *)controlView { return _controlView; }
- (void)setControlView:(NSControl *)controlView
{
    NSControl *replacement =
        [controlView isKindOfClass:[NSControl class]] ? controlView : nil;
    if (_controlView == replacement) return;
    _controlView = replacement;
    _cFlags.isLoaded = 0;
}
- (NSFont *)font { return _font; }
- (void)setFont:(NSFont *)font
{
    _font = font;
    [_controlView setNeedsDisplay:YES];
}
- (long long)alignment { return _cFlags.alignment; }
- (void)setAlignment:(long long)value
{
    _cFlags.alignment = (unsigned int)value & 7;
    [_controlView setNeedsDisplay:YES];
}
- (long long)userInterfaceLayoutDirection
{
    return _cFlags.layoutDirectionRTL ? 1 : 0;
}
- (void)setUserInterfaceLayoutDirection:(long long)direction
{
    // Tahoe only treats NSUserInterfaceLayoutDirectionRightToLeft (1) as RTL.
    _cFlags.layoutDirectionRTL = direction == 1;
}
- (BOOL)isBezeled { return _cFlags.bezeled; }
- (void)setBezeled:(BOOL)value
{
    _cFlags.bezeled = value != NO;
    [_controlView setNeedsDisplay:YES];
}
- (BOOL)isBordered { return _cFlags.bordered; }
- (void)setBordered:(BOOL)value
{
    _cFlags.bordered = value != NO;
    [_controlView setNeedsDisplay:YES];
}
- (long long)type { return _cFlags.type; }
- (long long)cellType { return _cFlags.type; }
- (void)setCellType:(long long)type
{
    if (type < 0) type = 0;
    if (type > 3) type = 3;
    _cFlags.type = (unsigned int)type;
}
- (void)setImagePosition:(long long)position
{
    // NSImageOnly (1) uses the vertically centered image-cell hit region.
    _cFlags.type = position == 1 ? 2U : 0U;
}

- (NSUInteger)focusRingType { return _cFlags.focusRingType; }
- (void)setFocusRingType:(NSUInteger)type
{
    _cFlags.focusRingType = (unsigned int)(type > 3 ? 0 : type);
}
- (BOOL)showsFirstResponder { return _cFlags.showsFirstResponder; }
- (void)setShowsFirstResponder:(BOOL)shows
{
    _cFlags.showsFirstResponder = shows != NO;
}
- (BOOL)refusesFirstResponder { return _cFlags.refusesFirstResponder; }
- (void)setRefusesFirstResponder:(BOOL)refuses
{
    _cFlags.refusesFirstResponder = refuses != NO;
}

- (NSRect)drawingRectForBounds:(NSRect)bounds
{
    CGFloat inset = (_cFlags.bordered || _cFlags.bezeled) ? 1.0 : 0.0;
    return NSInsetRect(bounds, inset, inset);
}

- (NSRect)imageRectForBounds:(NSRect)bounds
{
    if (_image == nil) return NSZeroRect;
    NSSize size = _image.size;
    if (size.width < 0.0) size.width = 0.0;
    if (size.height < 0.0) size.height = 0.0;
    return NSMakeRect(bounds.origin.x + (bounds.size.width - size.width) / 2.0,
                      bounds.origin.y + (bounds.size.height - size.height) / 2.0,
                      size.width, size.height);
}

- (NSRect)titleRectForBounds:(NSRect)bounds
{
    if (_image == nil || _cFlags.type == 2) return bounds;
    NSRect imageRect = [self imageRectForBounds:bounds];
    CGFloat gap = 4.0;
    if (_cFlags.layoutDirectionRTL) {
        CGFloat edge = imageRect.origin.x - gap;
        bounds.size.width = edge > bounds.origin.x ? edge - bounds.origin.x : 0.0;
    } else {
        CGFloat right = NSMaxX(imageRect) + gap;
        CGFloat edge = NSMaxX(bounds);
        bounds.origin.x = right;
        bounds.size.width = right < edge ? edge - right : 0.0;
    }
    return bounds;
}

- (NSSize)cellSize
{
    NSAttributedString *attributed = self.attributedStringValue;
    CTLineRef line = CTLineCreateWithAttributedString(
        (__bridge CFAttributedStringRef)attributed);
    CGFloat ascent = 0.0, descent = 0.0, leading = 0.0;
    CGFloat width = line == NULL ? 0.0 :
        (CGFloat)CTLineGetTypographicBounds(line, &ascent, &descent, &leading);
    if (line != NULL) CFRelease(line);
    NSSize size = _image != nil ? _image.size : NSZeroSize;
    if (_image != nil && self.stringValue.length != 0) size.width += 4.0;
    size.width += width;
    size.height = fmax(size.height, ascent + descent + leading);
    if (size.height <= 0.0) size.height = 16.0;
    if (_cFlags.bezeled || _cFlags.bordered) {
        size.width += 2.0;
        size.height += 2.0;
    }
    return size;
}
- (NSSize)cellSizeForBounds:(NSRect)bounds
{
    NSRect drawing = [self drawingRectForBounds:bounds];
    return NSMakeSize(drawing.size.width, drawing.size.height);
}

- (BOOL)startTrackingAt:(NSPoint)point inView:(id)view
{
    (void)point;
    (void)view;
    _okToTrack = !_cFlags.disabled;
    return _okToTrack;
}
- (BOOL)continueTracking:(NSPoint)lastPoint at:(NSPoint)point inView:(id)view
{
    (void)lastPoint;
    (void)point;
    (void)view;
    return _cFlags.actOnMouseDragged || !_cFlags.disabled;
}
- (void)stopTracking:(NSPoint)lastPoint at:(NSPoint)point
              inView:(id)view mouseIsUp:(BOOL)mouseIsUp
{
    (void)lastPoint;
    (void)point;
    (void)view;
    (void)mouseIsUp;
    _okToTrack = 0;
    _cFlags.highlighted = 0;
}
- (BOOL)trackMouse:(NSEvent *)event inRect:(NSRect)rect
            ofView:(id)view untilMouseUp:(BOOL)untilMouseUp
{
    if (event == nil || view == nil || _cFlags.disabled) return NO;
    NSPoint (^localPoint)(NSEvent *) = ^NSPoint(NSEvent *current) {
        NSPoint point = current.locationInWindow;
        if ([view respondsToSelector:@selector(convertPoint:fromView:)])
            point = [(id<PearsNSCellPointConversion>)view convertPoint:point
                                                              fromView:nil];
        return point;
    };
    NSPoint previous = localPoint(event);
    if (!NSMouseInRect(previous, rect, NO) ||
        ![self startTrackingAt:previous inView:view]) return NO;
    _okToTrack = 1;
    _cFlags.highlighted = 1;
    [self drawWithFrame:rect inView:view];
    NSEvent *current = event;
    BOOL mouseIsUp = NO;
    BOOL accepted = YES;
    BOOL cancelled = NO;
    NSApplication *application = NSApp;
    float delay = 0.5f;
    float interval = 0.075f;
    if ([self respondsToSelector:@selector(getPeriodicDelay:interval:)])
        [(id<PearsNSCellActionDispatch>)self getPeriodicDelay:&delay
                                                      interval:&interval];
    if (!isfinite(delay) || delay < 0.0) delay = 0.0;
    if (!isfinite(interval) || interval < 0.0) interval = 0.0;
    NSTimeInterval trackingStart = event.timestamp;
    NSTimeInterval nextRepeat = delay;
    NSTimeInterval repeatWait = delay;
    BOOL inside = YES;
    NSEventMask mask = (1ULL << NSEventTypeLeftMouseUp) |
        (1ULL << NSEventTypeLeftMouseDragged) |
        (1ULL << NSEventTypeRightMouseUp) |
        (1ULL << NSEventTypeRightMouseDragged) |
        (1ULL << NSEventTypeOtherMouseUp) |
        (1ULL << NSEventTypeOtherMouseDragged);
    while (application != nil && !mouseIsUp) {
        if (_cFlags.disabled ||
            ([_controlView respondsToSelector:@selector(isEnabled)] &&
             ![_controlView isEnabled]) ||
            ([_controlView respondsToSelector:@selector(isHiddenOrHasHiddenAncestor)] &&
             [_controlView isHiddenOrHasHiddenAncestor])) {
            accepted = NO;
            cancelled = YES;
            break;
        }
        current = [application nextEventMatchingMask:mask
            untilDate:_cFlags.continuous ?
                [NSDate dateWithTimeIntervalSinceNow:repeatWait] :
                [NSDate distantFuture]
            inMode:@"NSDefaultRunLoopMode"
            dequeue:YES];
        if (current == nil) {
            if (!_cFlags.continuous) break;
            if (inside && [self respondsToSelector:@selector(sendAction)])
                (void)[(id<PearsNSCellActionDispatch>)self sendAction];
            repeatWait = interval > 0.0f ? interval : 0.001f;
            nextRepeat += repeatWait;
            continue;
        }
        NSEventType type = current.type;
        mouseIsUp = type == NSEventTypeLeftMouseUp ||
            type == NSEventTypeRightMouseUp || type == NSEventTypeOtherMouseUp;
        NSPoint point = localPoint(current);
        inside = NSMouseInRect(point, rect, NO);
        if (inside != (_cFlags.highlighted != 0)) {
            _cFlags.highlighted = inside;
            [self drawWithFrame:rect inView:view];
        }
        if (!mouseIsUp && ![self continueTracking:previous at:point inView:view]) {
            accepted = NO;
            break;
        }
        previous = point;
        if (mouseIsUp && !inside) accepted = NO;
        if (!mouseIsUp && inside && _cFlags.continuous &&
            current.timestamp - trackingStart >= nextRepeat &&
            [self respondsToSelector:@selector(sendAction)]) {
            (void)[(id<PearsNSCellActionDispatch>)self sendAction];
            repeatWait = interval > 0.0f ? interval : 0.001f;
            nextRepeat = current.timestamp - trackingStart + repeatWait;
        }
        if (mouseIsUp || !accepted) break;
        if (!untilMouseUp && !_cFlags.actOnMouseDragged) break;
    }
    if (cancelled)
        mouseIsUp = NO;
    [self stopTracking:previous at:previous inView:view mouseIsUp:mouseIsUp];
    [self drawWithFrame:rect inView:view];
    if (accepted && mouseIsUp && !_cFlags.dontActOnMouseUp) {
        if ([self respondsToSelector:@selector(sendAction)])
            (void)[(id<PearsNSCellActionDispatch>)self sendAction];
        else if ([_controlView respondsToSelector:@selector(performClick:)])
            [_controlView performClick:self];
    }
    return accepted;
}
- (BOOL)keyDown:(NSEvent *)event inRect:(NSRect)rect ofView:(id)view
{
    (void)event; (void)rect; (void)view;
    return NO;
}
- (BOOL)keyUp:(NSEvent *)event inRect:(NSRect)rect ofView:(id)view
{
    (void)event; (void)rect; (void)view;
    return NO;
}

- (NSString *)accessibilityTitle { return self.title ?: @""; }
- (id)accessibilityValue { return self.objectValue; }
- (id)accessibilityRole { return NSAccessibilityCellRole; }
- (BOOL)isAccessibilityElement { return YES; }

- (NSUInteger)hitTestForEvent:(NSEvent *)event
                       inRect:(NSRect)rect
                       ofView:(id)view
{
    if (event == nil) {
        return 0;
    }

    NSPoint point = event.locationInWindow;
    if (view != nil &&
        [(id)view respondsToSelector:@selector(convertPoint:fromView:)]) {
        point = [(id<PearsNSCellPointConversion>)view convertPoint:point
                                                          fromView:nil];
    }
    if (!NSMouseInRect(point, rect, NO)) {
        return 0;
    }

    // Tahoe's type-0 path returns the content bit (1) and adds tracking bit
    // 4 when tracking is enabled. Its type-1 path evaluates the inset content
    // area; type-2 delegates to image-cell behavior; type-3 returns both bits.
    switch (_cFlags.type) {
        case 0:
            return (_cFlags.actOnMouseDown ? 1U : 5U);
        case 1: {
            if (rect.size.width <= 0.0 || rect.size.height <= 0.0) return 0;
            CGFloat inset = (_cFlags.bezeled || _cFlags.bordered) ? 1.0 : 0.0;
            NSRect contentRect = NSInsetRect(rect, inset, inset);
            return NSMouseInRect(point, contentRect, NO) ? 1U : 0U;
        }
        case 2: {
            NSRect imageRect = rect;
            if (_image != nil) {
                NSSize imageSize = _image.size;
                imageRect.size = imageSize;
                imageRect.origin.x +=
                    (rect.size.width - imageSize.width) / 2.0;
                if (_cFlags.vCentered) {
                    imageRect.origin.y +=
                        (rect.size.height - imageSize.height) / 2.0;
                }
            }
            return NSMouseInRect(point, imageRect, NO) ? 1U : 0U;
        }
        case 3:
            return 5U;
        default:
            return 0;
    }
}

- (NSImage *)image { return _image; }
- (void)setImage:(NSImage *)image
{
    if (image != nil && ![image isKindOfClass:[NSImage class]]) return;
    _image = image;
    [_controlView setNeedsDisplay:YES];
}

- (BOOL)wraps { return !_cFlags.singleLineMode; }
- (void)setWraps:(BOOL)value { _cFlags.singleLineMode = !value; }
- (unsigned long long)lineBreakMode { return _cFlags.lineBreakMode; }
- (void)setLineBreakMode:(unsigned long long)value
{
    _cFlags.lineBreakMode = (unsigned int)value & 7U;
    [_controlView setNeedsDisplay:YES];
}
- (BOOL)truncatesLastVisibleLine { return _cFlags.truncateLastLine; }
- (void)setTruncatesLastVisibleLine:(BOOL)value
{
    _cFlags.truncateLastLine = value != NO;
    [_controlView setNeedsDisplay:YES];
}
- (BOOL)isScrollable { return _cFlags.scrollable; }
- (void)setScrollable:(BOOL)value { _cFlags.scrollable = value != NO; }
- (BOOL)representsFormattedValue
{
    return [PearsNSCellAuxiliary(self, NO)[@"representsFormattedValue"] boolValue];
}
- (void)setRepresentsFormattedValue:(BOOL)value
{
    PearsNSCellAuxiliary(self, YES)[@"representsFormattedValue"] = @(value);
}
- (BOOL)sendsActionOnEndEditing { return _cFlags.sendsActionOnEndEditing; }
- (void)setSendsActionOnEndEditing:(BOOL)value { _cFlags.sendsActionOnEndEditing = value != NO; }
- (id)menu { return _menu; }
- (void)setMenu:(id)value
{
    _menu = value;
    _cFlags.menuWasSet = value != nil;
}
- (id)target
{
    PearsNSCellWeakTarget *box = PearsNSCellAuxiliary(self, NO)[@"target"];
    return box.value;
}
- (void)setTarget:(id)value
{
    if (value == nil) {
        [PearsNSCellAuxiliary(self, NO) removeObjectForKey:@"target"];
        return;
    }
    PearsNSCellWeakTarget *box = [[PearsNSCellWeakTarget alloc] init];
    box.value = value;
    PearsNSCellAuxiliary(self, YES)[@"target"] = box;
}
- (SEL)action
{
    NSValue *value = PearsNSCellAuxiliary(self, NO)[@"action"];
    return value == nil ? NULL : (SEL)[value pointerValue];
}
- (void)setAction:(SEL)value
{
    NSMutableDictionary *values = PearsNSCellAuxiliary(self, YES);
    if (value == NULL) [values removeObjectForKey:@"action"];
    else values[@"action"] = [NSValue valueWithPointer:(const void *)value];
}
- (BOOL)highlight:(BOOL)value withFrame:(NSRect)frame inView:(id)view
{
    (void)view;
    [self setHighlighted:value];
    [self drawWithFrame:frame inView:view];
    return YES;
}
- (void)editWithFrame:(NSRect)frame inView:(id)view editor:(id)editor
             delegate:(id)delegate event:(id)event
{
    (void)event;
    if (editor == nil) return;
    _cFlags.currentlyEditing = 1;
    if ([editor respondsToSelector:@selector(setString:)])
        [editor setString:self.stringValue];
    if ([editor respondsToSelector:@selector(setDelegate:)]) [editor setDelegate:delegate];
    if ([view respondsToSelector:@selector(addSubview:)]) [view addSubview:editor];
    if ([editor respondsToSelector:@selector(setFrame:)]) [editor setFrame:frame];
}
- (void)selectWithFrame:(NSRect)frame inView:(id)view editor:(id)editor
               delegate:(id)delegate start:(NSInteger)start length:(NSInteger)length
{
    [self editWithFrame:frame inView:view editor:editor delegate:delegate event:nil];
    // Field editors are supplied by text classes through optional selectors.
    if ([editor respondsToSelector:@selector(selectText:)])
        ((void (*)(id, SEL, id))objc_msgSend)(editor, @selector(selectText:), nil);
    else if ([editor respondsToSelector:@selector(setSelectedRange:)])
        ((void (*)(id, SEL, NSRange))objc_msgSend)(editor, @selector(setSelectedRange:),
            NSMakeRange((NSUInteger)MAX(start, 0), (NSUInteger)MAX(length, 0)));
}
- (void)endEditing:(id)editor
{
    NSString *edited = nil;
    if ([editor respondsToSelector:@selector(string)])
        edited = [editor string];
    else if ([editor respondsToSelector:@selector(stringValue)])
        edited = [editor stringValue];
    if ([edited isKindOfClass:[NSString class]]) {
        id object = nil;
        NSString *error = nil;
        BOOL valid = _formatter == nil ||
            [_formatter getObjectValue:&object forString:edited errorDescription:&error];
        if (valid) {
            _contents = (_formatter != nil && object != nil) ? [object copy] : [edited copy];
            _cFlags.invalidObjectValue = 0;
            _cFlags.hasInvalidObject = 0;
        } else {
            _cFlags.invalidObjectValue = 1;
            _cFlags.hasInvalidObject = 1;
        }
        _cachedAttributedStringValue = nil;
        _cachedAttributedStringGeneration = 0;
    }
    _cFlags.currentlyEditing = 0;
}
- (void)validateEditing
{
    if (_formatter == nil || ![_contents isKindOfClass:[NSString class]]) {
        _cFlags.invalidObjectValue = 0;
        return;
    }
    id object = nil;
    NSString *error = nil;
    if ([_formatter getObjectValue:&object forString:_contents errorDescription:&error]) {
        _contents = [object copy];
        _cFlags.invalidObjectValue = 0;
        _cFlags.hasInvalidObject = 0;
        _cachedAttributedStringValue = nil;
    } else {
        _cFlags.invalidObjectValue = 1;
        _cFlags.hasInvalidObject = 1;
    }
}
- (void)setUpFieldEditorAttributes:(id)editor
{
    if ([editor respondsToSelector:@selector(setFont:)]) [editor setFont:self.font];
    if ([editor respondsToSelector:@selector(setString:)]) [editor setString:self.stringValue];
}
- (id)copyWithZone:(NSZone *)zone
{
    NSCell *copy = [[[self class] allocWithZone:zone] initTextCell:self.stringValue];
    if (copy == nil) return nil;
    copy->_contents = [_contents copy];
    copy->_cFlags = _cFlags;
    copy->_image = _image;
    copy->_font = _font;
    copy->_formatter = _formatter;
    copy->_representedObject = _representedObject;
    copy->_menu = _menu;
    copy->_textAttributes = [_textAttributes mutableCopy];
    PearsNSCellAuxiliary(copy, YES)[@"representsFormattedValue"] =
        @(self.representsFormattedValue);
    if (self.action != NULL) [copy setAction:self.action];
    if (self.target != nil) [copy setTarget:self.target];
    return copy;
}

- (id)representedObject { return _representedObject; }
- (void)setRepresentedObject:(id)object { _representedObject = object; }

- (void)drawWithFrame:(NSRect)frame inView:(id)view
{
    if ([NSGraphicsContext currentContext].CGContext == NULL) return;
    if (!isfinite(frame.origin.x) || !isfinite(frame.origin.y) ||
        !isfinite(frame.size.width) || !isfinite(frame.size.height) ||
        frame.size.width <= 0.0 || frame.size.height <= 0.0)
        return;
    if (_cFlags.bezeled || _cFlags.bordered) {
        [([self isEnabled] ? [NSColor controlBackgroundColor] :
            [NSColor windowBackgroundColor]) setFill];
        NSRectFill(frame);
        [([self isEnabled] ? [NSColor grayColor] :
            [NSColor disabledControlTextColor]) setStroke];
        NSFrameRect(frame);
    }
    [self drawInteriorWithFrame:[self drawingRectForBounds:frame] inView:view];
    if (_cFlags.showsFirstResponder && _cFlags.focusRingType != 1 &&
        [_controlView respondsToSelector:@selector(window)]) {
        id window = [_controlView window];
        if ([window respondsToSelector:@selector(firstResponder)] &&
            [(id<PearsNSCellFocusWindow>)window firstResponder] == _controlView) {
            CGContextRef context = [NSGraphicsContext currentContext].CGContext;
            CGContextSaveGState(context);
            CGContextSetRGBStrokeColor(context, 0.20, 0.46, 0.86, 0.9);
            CGContextSetLineWidth(context, 2.0);
            CGContextStrokeRect(context, CGRectMake(frame.origin.x + 1.0,
                frame.origin.y + 1.0, fmax(0.0, frame.size.width - 2.0),
                fmax(0.0, frame.size.height - 2.0)));
            CGContextRestoreGState(context);
        }
    }
}

- (void)drawInteriorWithFrame:(NSRect)frame inView:(id)view
{
    (void)view;
    CGContextRef context = [NSGraphicsContext currentContext].CGContext;
    if (context == NULL) return;
    if (_image != nil) {
        NSRect imageRect = [self imageRectForBounds:frame];
        [_image drawInRect:imageRect fromRect:NSZeroRect
                 operation:NSCompositeSourceOver fraction:1.0];
    }
    NSAttributedString *string = self.attributedStringValue;
    if (string.length == 0) return;
    CTFontRef font = _font != nil ?
        CTFontCreateWithName((__bridge CFStringRef)_font.fontName, _font.pointSize, NULL) :
        CTFontCreateUIFontForLanguage(kCTFontUIFontSystem, 13.0, NULL);
    if (font == NULL) return;
    NSMutableAttributedString *rendered = [string mutableCopy];
    NSRange effective;
    if ([rendered attribute:(__bridge NSString *)kCTFontAttributeName
                    atIndex:0 effectiveRange:&effective] == nil)
        [rendered addAttribute:(__bridge NSString *)kCTFontAttributeName
                         value:(__bridge id)font
                         range:NSMakeRange(0, rendered.length)];
    if ([rendered attribute:(__bridge NSString *)kCTForegroundColorAttributeName
                    atIndex:0 effectiveRange:&effective] == nil) {
        NSColor *textColor = [self isEnabled] ? [NSColor controlTextColor] :
            [NSColor disabledControlTextColor];
        double red = 0.0, green = 0.0, blue = 0.0, alpha = 1.0;
        [textColor getRed:&red green:&green blue:&blue alpha:&alpha];
        CGContextSetRGBFillColor(context, red, green, blue, alpha);
    }
    // CTTypesetter honors explicit line breaks and wraps at the available
    // drawing width while retaining the caller's attributed runs.
    CTTypesetterRef typesetter = CTTypesetterCreateWithAttributedString(
        (__bridge CFAttributedStringRef)rendered);
    if (typesetter == NULL) {
        CFRelease(font);
        return;
    }
    NSRect titleRect = [self titleRectForBounds:frame];
    CGFloat lineHeight = CTFontGetSize(font) * 1.2;
    NSUInteger lineCount = (NSUInteger)fmax(1.0, floor(titleRect.size.height / lineHeight));
    CGContextSaveGState(context);
    CGContextClipToRect(context, titleRect);
    if (_cFlags.singleLineMode) {
        CTLineRef singleLine = CTLineCreateWithAttributedString(
            (__bridge CFAttributedStringRef)rendered);
        if (singleLine != NULL) {
            CGFloat ascent = 0.0, descent = 0.0, leading = 0.0;
            CGFloat width = (CGFloat)CTLineGetTypographicBounds(singleLine,
                &ascent, &descent, &leading);
            if (_cFlags.truncateLastLine && width > titleRect.size.width) {
                CTLineRef truncated = CTLineCreateTruncatedLine(singleLine,
                    titleRect.size.width, kCTLineTruncationEnd, NULL);
                if (truncated != NULL) {
                    CFRelease(singleLine);
                    singleLine = truncated;
                    width = (CGFloat)CTLineGetTypographicBounds(singleLine,
                        &ascent, &descent, &leading);
                }
            }
            CGFloat x = titleRect.origin.x;
            if (_cFlags.alignment == 1) x = NSMaxX(titleRect) - width;
            else if (_cFlags.alignment == 2)
                x += fmax(0.0, (titleRect.size.width - width) / 2.0);
            CGContextSetTextPosition(context, x,
                NSMaxY(titleRect) - descent - lineHeight);
            CTLineDraw(singleLine, context);
            CFRelease(singleLine);
        }
        CGContextRestoreGState(context);
        CFRelease(typesetter);
        CFRelease(font);
        return;
    }
    CFIndex index = 0;
    CGFloat y = NSMaxY(titleRect) - CTFontGetDescent(font) - lineHeight;
    while (index < (CFIndex)rendered.length && lineCount > 0) {
        CFIndex count = _cFlags.lineBreakMode == 1 ?
            CTTypesetterSuggestClusterBreak(typesetter, index, titleRect.size.width) :
            CTTypesetterSuggestLineBreak(typesetter, index, titleRect.size.width);
        if (count <= 0) break;
        CTLineRef wrappedLine = CTTypesetterCreateLine(typesetter,
            CFRangeMake(index, count));
        if (wrappedLine == NULL)
            break;
        CGFloat ascent = 0.0, descent = 0.0, leading = 0.0;
        CGFloat width = (CGFloat)CTLineGetTypographicBounds(wrappedLine,
            &ascent, &descent, &leading);
        CGFloat x = titleRect.origin.x;
        if (_cFlags.alignment == 1) x = NSMaxX(titleRect) - width;
        else if (_cFlags.alignment == 2)
            x += fmax(0.0, (titleRect.size.width - width) / 2.0);
        CGContextSetTextPosition(context, x, y);
        CTLineDraw(wrappedLine, context);
        CFRelease(wrappedLine);
        index += count;
        y -= lineHeight;
        lineCount--;
    }
    CGContextRestoreGState(context);
    CFRelease(typesetter);
    CFRelease(font);
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [super init];
    if (self == nil) return nil;

    // Decode durable cell state; owning control and rendering caches are
    // intentionally restored by their containing view.
    id value = [coder decodeObjectForKey:@"NSContents"];
    _contents = [value copy] ?: @"";
    _cFlags.disabled = [coder decodeBoolForKey:@"NSDisabled"];
    _cFlags.editable = [coder decodeBoolForKey:@"NSEditable"];
    _cFlags.selectable = [coder decodeBoolForKey:@"NSSelectable"];
    _cFlags.state = [coder decodeBoolForKey:@"NSState"];
    _cFlags.inMixedState = [coder decodeBoolForKey:@"NSMixedState"];
    _cFlags.highlighted = [coder decodeBoolForKey:@"NSHighlighted"];
    _cFlags.bezeled = [coder decodeBoolForKey:@"NSBezeled"];
    _cFlags.bordered = [coder decodeBoolForKey:@"NSBordered"];
    _cFlags.alignment = (unsigned int)[coder decodeIntegerForKey:@"NSAlignment"] & 7;
    _cFlags.invalidObjectValue = 0;
    _cFlags.hasInvalidObject = 0;
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:_contents forKey:@"NSContents"];
    [coder encodeBool:_cFlags.disabled forKey:@"NSDisabled"];
    [coder encodeBool:_cFlags.editable forKey:@"NSEditable"];
    [coder encodeBool:_cFlags.selectable forKey:@"NSSelectable"];
    [coder encodeBool:_cFlags.state forKey:@"NSState"];
    [coder encodeBool:_cFlags.inMixedState forKey:@"NSMixedState"];
    [coder encodeBool:_cFlags.highlighted forKey:@"NSHighlighted"];
    [coder encodeBool:_cFlags.bezeled forKey:@"NSBezeled"];
    [coder encodeBool:_cFlags.bordered forKey:@"NSBordered"];
    [coder encodeInteger:(NSInteger)_cFlags.alignment forKey:@"NSAlignment"];
}

@end
