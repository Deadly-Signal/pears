// SPDX-License-Identifier: MIT
#import <AppKit/NSRuleEditor.h>
#import <AppKit/NSPredicateEditor.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSPredicate.h>
#import <Foundation/NSCompoundPredicate.h>
#import <assert.h>

int main(void) {
    NSRuleEditor *editor = [[NSRuleEditor alloc] initWithFrame:NSMakeRect(0, 0, 320, 160)];
    assert(editor != nil);
    assert(editor.numberOfRows == 0);
    [editor insertRowAtIndex:0 withType:0 asSubrowOfRow:-1 animate:0];
    [editor setCriteria:@[@"name", @"equals"] andDisplayValues:@[@"Name", @"is"] forRowAtIndex:0];
    assert(editor.numberOfRows == 1);
    assert([[editor criteriaForRow:0] count] == 2);
    [editor selectRowIndexes:[NSIndexSet indexSetWithIndex:0] byExtendingSelection:0];
    assert([editor.selectedRowIndexes containsIndex:0]);
    [editor removeRowAtIndex:0];
    assert(editor.numberOfRows == 0);

    NSPredicateEditorRowTemplate *compound =
        [[NSPredicateEditorRowTemplate alloc] initWithCompoundTypes:@[@(NSAndPredicateType), @(NSOrPredicateType)]];
    NSPredicate *predicate = [compound predicateWithSubpredicates:@[]];
    assert(predicate != nil);
    NSPredicateEditor *predicateEditor = [[NSPredicateEditor alloc] initWithFrame:NSMakeRect(0, 0, 320, 160)];
    predicateEditor.rowTemplates = @[compound];
    assert(predicateEditor.rowTemplates.count == 1);
    return 0;
}
