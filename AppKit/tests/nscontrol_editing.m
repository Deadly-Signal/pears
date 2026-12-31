// SPDX-License-Identifier: MIT
// Cross-link control-cell editing, focus, tracking, drawing, and notification APIs.
#import <AppKit/NSControl.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSActionCell.h>
#import <AppKit/NSAccessibility.h>
#import <AppKit/NSFont.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSGraphicsContext.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSFormatter.h>

@interface NSEvent (PearsControlEditingFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode;
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button;
@end
@interface NSApplication (PearsControlTrackingFixture)
- (NSEvent *)nextEventMatchingMask:(NSEventMask)mask untilDate:(id)date
                           inMode:(NSString *)mode dequeue:(BOOL)dequeue;
@end
@interface NSControl (PearsControlTextEditingFixture)
- (Class)cellClass;
- (BOOL)textShouldEndEditing:(id)editor;
- (BOOL)isAccessibilityEnabled;
- (BOOL)isAccessibilityFocused;
- (id)accessibilityRole;
- (NSArray *)accessibilityChildren;
- (NSArray *)accessibilitySelectedChildren;
- (BOOL)accessibilityPerformPress;
- (void)textDidChange:(id)notification;
@end
@interface NSCell (PearsCellEditingFixture)
- (id)copyWithZone:(NSZone *)zone;
- (void)setWraps:(BOOL)value;
- (BOOL)wraps;
- (void)setLineBreakMode:(unsigned long long)value;
- (unsigned long long)lineBreakMode;
- (void)setTruncatesLastVisibleLine:(BOOL)value;
- (BOOL)truncatesLastVisibleLine;
- (void)endEditing:(id)editor;
- (BOOL)startTrackingAt:(NSPoint)point inView:(id)view;
- (BOOL)continueTracking:(NSPoint)lastPoint at:(NSPoint)point inView:(id)view;
- (void)stopTracking:(NSPoint)lastPoint at:(NSPoint)point
               inView:(id)view mouseIsUp:(BOOL)mouseIsUp;
@end
@interface NSActionCell (PearsActionCellEditingFixture)
@property (nonatomic, copy) NSString *alternateTitle;
@property (nonatomic, strong) id alternateImage;
@end

@interface EditingFormatter : NSFormatter
@end
@implementation EditingFormatter
- (NSString *)stringForObjectValue:(id)object { return [object description]; }
- (BOOL)getObjectValue:(id *)object forString:(NSString *)string
       errorDescription:(NSString **)error
{
    NSInteger value = string.integerValue;
    if (string.length == 0) {
        if (error != NULL) *error = @"empty value";
        return NO;
    }
    if (object != NULL) *object = @(value);
    return YES;
}
@end

@interface EditingDelegate : NSObject
@property (nonatomic) NSInteger failures;
- (void)control:(id)control didFailToFormatString:(NSString *)string
 errorDescription:(NSString *)description;
@end
@implementation EditingDelegate
- (void)control:(id)control didFailToFormatString:(NSString *)string
 errorDescription:(NSString *)description
{
    (void)control; (void)string; (void)description;
    self.failures++;
}
@end

@interface EditingControl : NSControl
@property (nonatomic, weak) id delegate;
@end
@implementation EditingControl
@end

@interface TrackingApplication : NSApplication
@property (nonatomic, strong) NSEvent *nextEvent;
@end
@implementation TrackingApplication
- (NSEvent *)nextEventMatchingMask:(NSEventMask)mask untilDate:(id)date
                           inMode:(NSString *)mode dequeue:(BOOL)dequeue
{
    (void)mask; (void)date; (void)mode; (void)dequeue;
    NSEvent *event = self.nextEvent;
    self.nextEvent = nil;
    return event;
}
@end

@interface EditingFieldEditor : NSObject
@property (nonatomic, copy) NSString *string;
@end
@implementation EditingFieldEditor
@end

@interface EditingTarget : NSObject
@property (nonatomic) NSInteger calls;
- (void)activate:(id)sender;
@end
@implementation EditingTarget
- (void)activate:(id)sender { (void)sender; self.calls++; }
@end

@interface EditingNotificationProbe : NSObject
@property (nonatomic) NSInteger count;
- (void)changed:(NSNotification *)notification;
@end
@implementation EditingNotificationProbe
- (void)changed:(NSNotification *)notification { (void)notification; self.count++; }
@end

int main(void)
{
    EditingControl *control = [[EditingControl alloc]
        initWithFrame:NSMakeRect(0, 0, 80, 24)];
    NSActionCell *cell = [[NSActionCell alloc] initTextCell:@"seed"];
    [control setCell:cell];
    if (control.cell != cell || cell.controlView != control ||
        ![control.stringValue isEqualToString:@"seed"])
        return 1;

    control.stringValue = @"42";
    control.integerValue = 42;
    if (control.integerValue != 42 || ![control.stringValue isEqualToString:@"42"])
        return 2;
    control.objectValue = @17;
    if (![control.objectValue isEqual:@17])
        return 3;
    control.attributedStringValue = [[NSAttributedString alloc] initWithString:@"formatted"];
    if (![control.attributedStringValue.string isEqualToString:@"formatted"])
        return 4;
    control.formatter = [EditingFormatter new];
    EditingDelegate *delegate = [EditingDelegate new];
    control.delegate = delegate;
    EditingFieldEditor *fieldEditor = [EditingFieldEditor new];
    fieldEditor.string = @"27";
    if (![control textShouldEndEditing:fieldEditor])
        return 9;
    [cell endEditing:fieldEditor];
    if (![control.formatter isKindOfClass:[EditingFormatter class]] ||
        ![control.objectValue isEqual:@27])
        return 11;
    fieldEditor.string = @"";
    if ([control textShouldEndEditing:fieldEditor] || delegate.failures != 1)
        return 12;

    EditingTarget *target = [EditingTarget new];
    control.target = target;
    control.action = @selector(activate:);
    [control performClick:nil];
    if (target.calls != 1 || ![control acceptsFirstResponder] ||
        ![control becomeFirstResponder])
        return 5;
    NSEvent *space = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown keyCode:49];
    [control keyDown:space];
    if (target.calls != 2)
        return 6;
    (void)[control resignFirstResponder];

    EditingNotificationProbe *probe = [EditingNotificationProbe new];
    id token = [[NSNotificationCenter defaultCenter]
        addObserverForName:@"NSControlTextDidChangeNotification" object:control
        queue:nil usingBlock:^(NSNotification *notification) {
            [probe changed:notification];
        }];
    [control textDidChange:nil];
    [[NSNotificationCenter defaultCenter] removeObserver:token];
    if (probe.count != 1)
        return 7;
    if (![control.accessibilityRole isEqual:NSAccessibilityGroupRole] ||
        !control.isAccessibilityEnabled || control.isAccessibilityFocused ||
        control.accessibilityChildren.count != 0 ||
        control.accessibilitySelectedChildren.count != 0 ||
        ![control accessibilityPerformPress] || target.calls != 3)
        return 13;

    NSSize size = [cell cellSizeForBounds:control.bounds];
    if (size.width < 0 || size.height < 0)
        return 8;
    [cell setFont:[NSFont systemFontOfSize:14.0]];
    [cell setAlignment:2];
    [cell setWraps:NO];
    [cell setLineBreakMode:1];
    [cell setTruncatesLastVisibleLine:YES];
    NSActionCell *copy = [cell copyWithZone:NULL];
    if (copy == nil || copy == cell || copy.alignment != 2 ||
        copy.lineBreakMode != 1 || copy.wraps ||
        !copy.truncatesLastVisibleLine || copy.font != cell.font)
        return 14;
    copy.alternateTitle = @"Alternate";
    if (![copy.alternateTitle isEqualToString:@"Alternate"])
        return 15;
    [cell drawWithFrame:control.bounds inView:control];

    if (![cell startTrackingAt:NSMakePoint(8, 8) inView:control] ||
        ![cell continueTracking:NSMakePoint(8, 8) at:NSMakePoint(9, 9) inView:control])
        return 10;
    [cell stopTracking:NSMakePoint(8, 8) at:NSMakePoint(9, 9)
        inView:control mouseIsUp:YES];
    NSApplication *savedApplication = NSApp;
    TrackingApplication *application = [TrackingApplication new];
    application.nextEvent = [[NSEvent alloc]
        initPearsWithType:NSEventTypeLeftMouseUp keyCode:0
        location:NSMakePoint(8, 8) button:0];
    NSApp = application;
    NSEvent *down = [[NSEvent alloc] initPearsWithType:NSEventTypeLeftMouseDown
        keyCode:0 location:NSMakePoint(8, 8) button:0];
    NSInteger previousCalls = target.calls;
    BOOL tracked = [cell trackMouse:down inRect:control.bounds ofView:control
                      untilMouseUp:YES];
    NSApp = savedApplication;
    if (!tracked || target.calls != previousCalls + 1 || cell.isHighlighted)
        return 16;
    return 0;
}
