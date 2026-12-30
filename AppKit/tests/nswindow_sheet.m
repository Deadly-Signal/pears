// SPDX-License-Identifier: MIT
// Exercise attached sheet bookkeeping without requiring a WindowServer.
#import <AppKit/NSWindow.h>
#import <Foundation/NSArray.h>
#import <objc/runtime.h>

@interface SheetFixtureWindow : NSWindow
@property BOOL orderedFront;
@property BOOL orderedOut;
@end

@implementation SheetFixtureWindow
- (void)makeKeyAndOrderFront:(id)sender { (void)sender; self.orderedFront = YES; }
- (void)orderOut:(id)sender { (void)sender; self.orderedOut = YES; }
@end

@interface EditingFixtureWindow : NSWindow
@property BOOL endedEditing;
@end

@implementation EditingFixtureWindow
- (BOOL)makeFirstResponder:(NSResponder *)responder
{
    if (responder == nil)
        self.endedEditing = YES;
    return YES;
}
@end

int main(void)
{
    SheetFixtureWindow *parent = [[SheetFixtureWindow alloc] init];
    SheetFixtureWindow *sheet = [[SheetFixtureWindow alloc] init];
    __block NSInteger response = -9999;
    __block unsigned int completions = 0;
    [parent beginSheet:sheet completionHandler:^(NSInteger value) {
        response = value;
        completions++;
    }];
    BOOL attached = parent.attachedSheet == sheet && sheet.sheetParent == parent &&
                    sheet.isSheet && parent.sheets.count == 1 && sheet.orderedFront;
    [parent endSheet:sheet returnCode:42];
    [parent endSheet:sheet returnCode:43];
    BOOL completed = response == 42 && completions == 1 && sheet.orderedOut &&
                     parent.attachedSheet == nil && parent.sheets.count == 0 &&
                     sheet.sheetParent == nil && !sheet.isSheet;

    EditingFixtureWindow *editingWindow = [[EditingFixtureWindow alloc] init];
    Ivar editorSlot = class_getInstanceVariable([NSWindow class], "_fieldEditor");
    if (editorSlot == NULL)
        return 2;
    object_setIvar(editingWindow, editorSlot, [[NSObject alloc] init]);
    [editingWindow endEditingFor:editingWindow];
    BOOL editingEnded = editingWindow.endedEditing;
    editingWindow.endedEditing = NO;
    [editingWindow endEditingFor:[[NSObject alloc] init]];
    BOOL unrelatedEditorPreserved = !editingWindow.endedEditing;
    SheetFixtureWindow *closingParent = [[SheetFixtureWindow alloc] init];
    SheetFixtureWindow *closingSheet = [[SheetFixtureWindow alloc] init];
    __block NSInteger closeResponse = -9999;
    [closingParent beginSheet:closingSheet completionHandler:^(NSInteger value) {
        closeResponse = value;
    }];
    [closingParent close];
    BOOL parentCloseEndedSheet = closeResponse == -1000 &&
        closingParent.attachedSheet == nil && closingSheet.sheetParent == nil &&
        closingSheet.orderedOut;
    SheetFixtureWindow *rejectedSheet = [[SheetFixtureWindow alloc] init];
    [closingParent beginSheet:rejectedSheet completionHandler:nil];
    BOOL closedParentRejectedSheet = closingParent.attachedSheet == nil &&
        rejectedSheet.sheetParent == nil;
    SheetFixtureWindow *sheetCloseParent = [[SheetFixtureWindow alloc] init];
    SheetFixtureWindow *sheetClosingItself = [[SheetFixtureWindow alloc] init];
    __block NSInteger sheetCloseResponse = -9999;
    __block unsigned int sheetCloseCompletions = 0;
    [sheetCloseParent beginSheet:sheetClosingItself completionHandler:^(NSInteger value) {
        sheetCloseResponse = value;
        sheetCloseCompletions++;
    }];
    [sheetClosingItself close];
    BOOL sheetCloseFinishedParentState = sheetCloseResponse == -1000 &&
        sheetCloseCompletions == 1 && sheetCloseParent.attachedSheet == nil &&
        sheetClosingItself.sheetParent == nil;
    return attached && completed && editingEnded && unrelatedEditorPreserved &&
        parentCloseEndedSheet && closedParentRejectedSheet &&
        sheetCloseFinishedParentState ? 0 : 1;
}
