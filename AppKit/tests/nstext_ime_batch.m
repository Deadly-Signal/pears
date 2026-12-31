// SPDX-License-Identifier: MIT
// Focused regressions for editor synchronization and text-input composition.
#import <AppKit/NSText.h>
#import <AppKit/NSTextField.h>
#import <AppKit/NSEvent.h>
#import "../src/NSTextFieldInput.h"

@interface NSEvent (NSTextIMEFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                        location:(NSPoint)location button:(NSInteger)button
                          deltaX:(double)deltaX deltaY:(double)deltaY
                         precise:(BOOL)precise modifierFlags:(NSEventModifierFlags)flags;
@end

@interface NSTextIMETranslator : NSObject <PearsTextFieldInputSource>
@end

@implementation NSTextIMETranslator
- (NSString *)charactersForKeyEvent:(id)event
{
    return [(NSEvent *)event keyCode] == 2 ? @"語" : nil;
}
@end

int main(void)
{
    NSTextField *field = [[NSTextField alloc] initWithFrame:NSZeroRect];
    NSText *editor = [[NSText alloc] initWithFrame:NSZeroRect];
    field.editable = YES;
    field.selectable = YES;
    field.stringValue = @"ab";
    field.selectedRange = NSMakeRange(1, 0);
    [field setFieldEditor:editor];
    if (!editor.isFieldEditor || !editor.isEditable ||
        ![editor.string isEqualToString:@"ab"] ||
        !NSEqualRanges(editor.selectedRange, NSMakeRange(1, 0)))
        return 1;
    [editor replaceCharactersInRange:NSMakeRange(1, 1) withString:@"Z"];
    if (![field.stringValue isEqualToString:@"aZ"] ||
        ![editor.string isEqualToString:@"aZ"])
        return 12;
    field.stringValue = @"ab";
    field.selectedRange = NSMakeRange(1, 0);

    [field setMarkedText:@"仮" selectedRange:NSMakeRange(1, 0)
         replacementRange:NSMakeRange(NSNotFound, 0)];
    if (![field.stringValue isEqualToString:@"a仮b"] ||
        ![editor.string isEqualToString:@"a仮b"] || !field.hasMarkedText)
        return 2;
    [field setMarkedText:@"漢字" selectedRange:NSMakeRange(2, 0)
         replacementRange:NSMakeRange(NSNotFound, 0)];
    if (![field.stringValue isEqualToString:@"a漢字b"] ||
        !NSEqualRanges(field.markedRange, NSMakeRange(1, 2)))
        return 3;
    [field insertText:@"漢"];
    if (![field.stringValue isEqualToString:@"a漢b"] || field.hasMarkedText ||
        ![editor.string isEqualToString:@"a漢b"])
        return 4;

    [field setInputSourceCharactersForKeyCode:0 characters:@"é"];
    field.selectedRange = NSMakeRange(3, 0);
    NSEvent *event = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown
        keyCode:0 location:NSZeroPoint button:0 deltaX:0 deltaY:0 precise:NO
        modifierFlags:0];
    [field keyDown:event];
    if (![field.stringValue isEqualToString:@"a漢éb"])
        return 5;
    [field setInputSourceCharactersForKeyCode:0 characters:@"x"];
    [field setInputSourceCharactersForKeyCode:1 characters:@"y"];
    field.selectedRange = NSMakeRange(4, 0);
    NSEvent *untranslated = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown
        keyCode:2 location:NSZeroPoint button:0 deltaX:0 deltaY:0 precise:NO
        modifierFlags:0];
    [field keyDown:untranslated];
    if (![field.stringValue isEqualToString:@"a漢éb"])
        return 6;
    [field setInputSourceCharactersForKeyCode:2 characters:@"界"];
    [field keyDown:untranslated];
    if (![field.stringValue isEqualToString:@"a漢é界b"])
        return 7;
    NSTextIMETranslator *translator = [[NSTextIMETranslator alloc] init];
    [field setInputSourceTranslator:translator];
    if (![field hasInputSourceTranslator])
        return 9;
    [field keyDown:untranslated];
    if (![field.stringValue isEqualToString:@"a漢é界語b"])
        return 10;
    [field setInputSourceTranslator:nil];
    if ([field hasInputSourceTranslator])
        return 11;
    [field setFieldEditor:nil];
    if (field.fieldEditor != nil)
        return 8;
    return 0;
}
