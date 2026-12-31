// SPDX-License-Identifier: MIT
#import <AppKit/NSSecureTextView.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSGraphics.h>
#import <Foundation/NSString.h>
#import <objc/message.h>
#import <objc/runtime.h>

@interface NSSecureTextView (PearsSecureTextViewHooks)
- (void)cut:(id)sender;
- (void)paste:(id)sender;
- (void)pasteAsPlainText:(id)sender;
- (void)complete:(id)sender;
- (void)checkSpelling:(id)sender;
- (void)startSpeaking:(id)sender;
- (void)orderFrontSubstitutionsPanel:(id)sender;
- (void)showGuessPanel:(id)sender;
- (void)becomeKeyWindow;
- (void)resignKeyWindow;
- (void)setMarkedText:(id)value selectedRange:(NSRange)range
      replacementRange:(NSRange)replacement;
- (void)didChangeText;
- (void)drawRect:(NSRect)rect;
- (NSRect)accessibilityFrame;
@end

@interface NSTextView (PearsSecureTextViewSuperclassHooks)
- (void)setMarkedText:(id)value selectedRange:(NSRange)range
      replacementRange:(NSRange)replacement;
@end

static void PearsSecureInputCall(NSSecureTextView *view, BOOL enable)
{
    Class eventClass = NSClassFromString(@"NSEvent");
    SEL selector = enable ? NSSelectorFromString(@"_beginSecureEventInput") :
                            NSSelectorFromString(@"_endSecureEventInput");
    if ([eventClass respondsToSelector:selector]) {
        ((void (*)(id, SEL))objc_msgSend)(eventClass, selector);
    } else {
        (void)view;
    }
}

@implementation NSSecureTextView
+ (instancetype)secureTextViewForWindow:(id)window
{
    (void)window;
    return [[self alloc] initWithFrame:NSZeroRect];
}
- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        _sdvFlags._secureInput = 1;
        [super setRichText:NO];
        [super setSelectable:YES];
        [super setImportsGraphics:NO];
    }
    return self;
}
- (void)enableSecureInput:(BOOL)enabled
{
    BOOL requested = enabled != NO;
    if ((_sdvFlags._secureInput != 0) == requested)
        return;
    _sdvFlags._secureInput = requested ? 1U : 0U;
    PearsSecureInputCall(self, requested);
    [self setNeedsDisplay:YES];
}
- (BOOL)becomeFirstResponder
{
    BOOL became = [super becomeFirstResponder];
    if (became) [self enableSecureInput:YES];
    return became;
}
- (BOOL)resignFirstResponder
{
    BOOL resigned = [super resignFirstResponder];
    if (resigned) [self enableSecureInput:NO];
    return resigned;
}
- (void)becomeKeyWindow
{
    if (self.window.firstResponder == self)
        [self enableSecureInput:YES];
}
- (void)resignKeyWindow
{
    [self enableSecureInput:NO];
}
- (void)setRichText:(BOOL)richText { (void)richText; [super setRichText:NO]; }
- (void)setSelectable:(BOOL)selectable { [super setSelectable:selectable]; }
- (void)setImportsGraphics:(BOOL)importsGraphics
{
    // Secure text views never accept graphics, regardless of the caller's request.
    [super setImportsGraphics:NO];
    (void)importsGraphics;
}
- (void)copy:(id)sender { (void)sender; }
- (void)cut:(id)sender { (void)sender; }
- (void)paste:(id)sender { (void)sender; }
- (void)pasteAsPlainText:(id)sender { (void)sender; }
- (void)complete:(id)sender { (void)sender; }
- (void)checkSpelling:(id)sender { (void)sender; }
- (void)startSpeaking:(id)sender { (void)sender; }
- (void)orderFrontSubstitutionsPanel:(id)sender { (void)sender; }
- (void)showGuessPanel:(id)sender { (void)sender; }
- (NSArray *)readablePasteboardTypes { return @[]; }
- (NSArray *)writablePasteboardTypes { return @[]; }
- (BOOL)writeSelectionToPasteboard:(id)pasteboard type:(id)type
{
    (void)pasteboard; (void)type;
    return NO;
}
- (void)setMarkedText:(id)value selectedRange:(NSRange)range
      replacementRange:(NSRange)replacement
{
    NSString *plain = [value isKindOfClass:[NSString class]] ? value :
        ([value respondsToSelector:@selector(string)] ? [value string] : @"");
    [super setMarkedText:plain selectedRange:range replacementRange:replacement];
}
- (void)flagsChanged:(NSEvent *)event
{
    [super flagsChanged:event];
    BOOL caps = (event.modifierFlags & NSEventModifierFlagCapsLock) != 0;
    if ((_sdvFlags._capsLockDown != 0) != caps) {
        _sdvFlags._capsLockDown = caps;
        _sdvFlags._invalidated = 1;
        [self setNeedsDisplay:YES];
    }
}
- (void)getCapsLockRect:(NSRect *)capsRect numLockRect:(NSRect *)numRect
{
    NSRect bounds = self.bounds;
    NSRect caps = NSZeroRect;
    NSRect numeric = NSZeroRect;
    if (_sdvFlags._capsLockDown)
        caps = NSMakeRect(NSMaxX(bounds) - 14.0, NSMaxY(bounds) - 14.0, 10.0, 10.0);
    if (_sdvFlags._numLockDown)
        numeric = NSMakeRect(NSMaxX(bounds) - 14.0, NSMaxY(bounds) - 26.0, 10.0, 10.0);
    if (capsRect != NULL) *capsRect = caps;
    if (numRect != NULL) *numRect = numeric;
}
- (void)drawRect:(NSRect)rect
{
    [super drawRect:rect];
    NSRect caps, numeric;
    [self getCapsLockRect:&caps numLockRect:&numeric];
    [[NSColor controlTextColor] setFill];
    if (!NSIsEmptyRect(caps)) NSRectFill(caps);
    if (!NSIsEmptyRect(numeric)) NSRectFill(numeric);
    _sdvFlags._invalidated = 0;
}
- (void)didChangeText
{
    [super didChangeText];
    [self setNeedsDisplay:YES];
}
- (id)itemsForSharingServiceInRanges:(id)ranges
{
    (void)ranges;
    return @[];
}
- (id)accessibilityValueAttribute { return @"••••••"; }
- (id)accessibilityRTFForRangeAttributeForParameter:(id)parameter
{
    (void)parameter;
    return nil;
}
@end
