// SPDX-License-Identifier: MIT
#import <AppKit/NSForm.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSTextField.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNotification.h>

@interface NSForm (PearsFormEditingTest)
- (BOOL)control:(id)control textShouldEndEditing:(id)editor;
- (void)controlTextDidEndEditing:(NSNotification *)notification;
@end

int main(void)
{
    NSForm *form = [[NSForm alloc] initWithFrame:NSMakeRect(0.0, 0.0, 180.0, 30.0)];
    NSCell *cell = [form addEntry:@"Initial"];
    [form selectTextAtIndex:0];
    NSArray *subviews = form.subviews;
    NSTextField *editor = subviews.count > 0 ? subviews.lastObject : nil;
    if (editor == nil || ![editor isKindOfClass:[NSTextField class]] ||
        form.selectedCell != cell || !editor.isEditable ||
        ![editor.stringValue isEqualToString:@"Initial"])
        return 1;

    editor.stringValue = @"Committed";
    if (![form control:editor textShouldEndEditing:editor])
        return 2;
    NSNotification *ended = [NSNotification notificationWithName:@"test"
                                                            object:editor];
    [form controlTextDidEndEditing:ended];
    return [cell.stringValue isEqualToString:@"Committed"] &&
        form.subviews.count == 0 ? 0 : 3;
}
