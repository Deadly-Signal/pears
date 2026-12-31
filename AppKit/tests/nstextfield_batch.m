// SPDX-License-Identifier: MIT
// Regression checks for text-field sizing, placeholder storage, and end editing.
#import <AppKit/NSTextField.h>
#import <AppKit/NSTextFieldCell.h>
#import <Foundation/NSAttributedString.h>

@interface NSTextFieldBatchDelegate : NSObject <NSTextFieldDelegate>
@property (nonatomic) NSUInteger ended;
@property (nonatomic) NSUInteger commands;
@end

@implementation NSTextFieldBatchDelegate
- (void)controlTextDidEndEditing:(NSNotification *)notification
{
    (void)notification;
    self.ended++;
}
- (signed char)control:(id)control textView:(id)view doCommandBySelector:(SEL)selector
{
    (void)control;
    (void)view;
    (void)selector;
    self.commands++;
    return YES;
}
@end

int main(void)
{
    NSTextField *field = [[NSTextField alloc] initWithFrame:NSMakeRect(2, 3, 140, 24)];
    NSTextFieldCell *cell = [[NSTextFieldCell alloc] initTextCell:@""];
    [field setCell:cell];
    field.bordered = YES;
    field.bezelStyle = 2;
    NSRect drawing = [field drawingRectForBounds:field.bounds];
    if (drawing.origin.x <= field.bounds.origin.x ||
        drawing.size.width >= field.bounds.size.width ||
        !NSEqualRects(drawing, [field titleRectForBounds:field.bounds]))
        return 1;
    if (drawing.origin.x != field.bounds.origin.x + 4.0 ||
        drawing.origin.y != field.bounds.origin.y + 2.0 ||
        drawing.size.width != field.bounds.size.width - 8.0 ||
        drawing.size.height != field.bounds.size.height - 4.0)
        return 5;

    cell.placeholderAttributedString = [[NSAttributedString alloc] initWithString:@"Hint"];
    if (![cell.placeholderString isEqualToString:@"Hint"] ||
        cell.placeholderAttributedString.length != 4)
        return 2;
    cell.placeholderString = @"";
    if (cell.placeholderAttributedString != nil)
        return 3;

    NSTextFieldBatchDelegate *delegate = [[NSTextFieldBatchDelegate alloc] init];
    field.delegate = delegate;
    [field textView:field doCommandBySelector:sel_registerName("insertNewline:")];
    [field textDidEndEditing:nil];
    if (delegate.commands != 1 || delegate.ended != 1)
        return 4;
    return 0;
}
