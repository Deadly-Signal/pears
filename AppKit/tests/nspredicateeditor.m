// SPDX-License-Identifier: MIT
#import <AppKit/NSPredicateEditor.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSPredicate.h>
#import <Foundation/NSCompoundPredicate.h>
#import <assert.h>

int main(void) {
    NSPredicateEditorRowTemplate *template =
        [[NSPredicateEditorRowTemplate alloc] initWithCompoundTypes:@[@(NSAndPredicateType)]];
    NSPredicate *compound = [template predicateWithSubpredicates:@[]];
    assert(compound != nil);
    assert([template matchForPredicate:compound] == 1.0);

    NSPredicateEditor *editor = [[NSPredicateEditor alloc] initWithFrame:NSMakeRect(0, 0, 360, 180)];
    editor.rowTemplates = @[template];
    assert(editor.rowTemplates.count == 1);
    [editor setObjectValue:compound];
    assert(editor.objectValue != nil);
    return 0;
}
