// SPDX-License-Identifier: MIT
// Exercise attached sheet bookkeeping without requiring a WindowServer.
#import <AppKit/NSWindow.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSTextField.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNotification.h>
#import <objc/runtime.h>

@interface NSEvent (PearsChromeFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button;
@end
@interface NSWindow (PearsChromeLeaveFixture)
- (void)pearsPointerLeftWindow;
@end

@interface SheetFixtureWindow : NSWindow
@property BOOL orderedFront;
@property BOOL orderedOut;
@property BOOL parentDetachedWhenOrderedOut;
@property (nonatomic, weak) NSWindow *parentToReenter;
@end

@implementation SheetFixtureWindow
- (void)makeKeyAndOrderFront:(id)sender { (void)sender; self.orderedFront = YES; }
- (void)orderOut:(id)sender
{
    (void)sender;
    self.parentDetachedWhenOrderedOut = self.sheetParent == nil;
    self.orderedOut = YES;
    [self.parentToReenter endSheet:self returnCode:99];
}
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

@interface EndEditingProbe : NSObject <NSTextFieldDelegate>
@property NSUInteger endCount;
@property NSUInteger actionCount;
- (void)commitField:(id)sender;
@end

@implementation EndEditingProbe
- (void)commitField:(id)sender { (void)sender; self.actionCount++; }
- (void)controlTextDidEndEditing:(NSNotification *)notification
{
    if ([notification.object isKindOfClass:[NSTextField class]])
        self.endCount++;
}
@end

@interface FixtureFieldEditor : NSObject
@property (nonatomic, weak) id delegate;
@property NSUInteger unmarkCount;
- (void)unmarkText;
@end
@implementation FixtureFieldEditor
- (void)unmarkText { self.unmarkCount++; }
@end

@interface ChromeFixtureWindow : NSWindow
@property NSInteger closeCount;
@property NSInteger miniaturizeCount;
@property NSInteger zoomCount;
@property NSInteger displayCount;
@end

@implementation ChromeFixtureWindow
- (NSWindowStyleMask)styleMask { return NSWindowStyleMaskTitled; }
- (NSRect)frame { return NSMakeRect(0.0, 0.0, 200.0, 100.0); }
- (BOOL)isKeyWindow { return YES; }
- (void)display { self.displayCount++; }
- (void)performClose:(id)sender { (void)sender; self.closeCount++; }
- (void)performMiniaturize:(id)sender { (void)sender; self.miniaturizeCount++; }
- (void)performZoom:(id)sender { (void)sender; self.zoomCount++; }
- (void)sendPointerType:(NSEventType)type at:(NSPoint)location
{
    NSEvent *event = [[NSEvent alloc] initPearsWithType:type keyCode:0
        location:location button:0];
    [self sendEvent:event];
}
@end

int main(void)
{
    ChromeFixtureWindow *chrome = [[ChromeFixtureWindow alloc] init];
    [chrome sendPointerType:NSEventTypeMouseMoved at:NSMakePoint(14.0, 85.0)];
    NSInteger firstHoverDrawCount = chrome.displayCount;
    [chrome sendPointerType:NSEventTypeMouseMoved at:NSMakePoint(14.0, 85.0)];
    BOOL stableHoverAvoidsRedraw = chrome.displayCount == firstHoverDrawCount;
    [chrome sendPointerType:NSEventTypeMouseMoved at:NSMakePoint(31.0, 85.0)];
    BOOL movingAcrossButtonsRedraws = chrome.displayCount > firstHoverDrawCount;
    NSInteger beforePointerLeave = chrome.displayCount;
    [chrome pearsPointerLeftWindow];
    BOOL leavingWindowClearsHover = chrome.displayCount > beforePointerLeave;
    NSInteger afterPointerLeave = chrome.displayCount;
    [chrome pearsPointerLeftWindow];
    leavingWindowClearsHover = leavingWindowClearsHover &&
        chrome.displayCount == afterPointerLeave;
    NSInteger beforePress = chrome.displayCount;
    [chrome sendPointerType:NSEventTypeLeftMouseDown at:NSMakePoint(14.0, 85.0)];
    BOOL pressDoesNotActivate = chrome.closeCount == 0 && chrome.displayCount > beforePress;
    [chrome sendPointerType:NSEventTypeLeftMouseDragged at:NSMakePoint(80.0, 85.0)];
    [chrome sendPointerType:NSEventTypeLeftMouseUp at:NSMakePoint(80.0, 85.0)];
    BOOL releaseOutsideDoesNotActivate = chrome.closeCount == 0;
    [chrome sendPointerType:NSEventTypeLeftMouseDown at:NSMakePoint(14.0, 85.0)];
    [chrome sendPointerType:NSEventTypeLeftMouseUp at:NSMakePoint(14.0, 85.0)];
    [chrome sendPointerType:NSEventTypeLeftMouseDown at:NSMakePoint(31.0, 85.0)];
    [chrome sendPointerType:NSEventTypeLeftMouseUp at:NSMakePoint(31.0, 85.0)];
    [chrome sendPointerType:NSEventTypeLeftMouseDown at:NSMakePoint(48.0, 85.0)];
    [chrome sendPointerType:NSEventTypeLeftMouseUp at:NSMakePoint(48.0, 85.0)];
    BOOL allTitlebarButtonsActivateOnMatchingRelease = chrome.closeCount == 1 &&
        chrome.miniaturizeCount == 1 && chrome.zoomCount == 1;

    SheetFixtureWindow *parent = [[SheetFixtureWindow alloc] init];
    SheetFixtureWindow *sheet = [[SheetFixtureWindow alloc] init];
    sheet.parentToReenter = parent;
    __block NSInteger response = -9999;
    __block unsigned int completions = 0;
    __block BOOL completionSawDetachedSheet = NO;
    [parent beginSheet:sheet completionHandler:^(NSInteger value) {
        response = value;
        completions++;
        completionSawDetachedSheet = sheet.sheetParent == nil &&
            parent.attachedSheet == nil && sheet.orderedOut;
    }];
    BOOL attached = parent.attachedSheet == sheet && sheet.sheetParent == parent &&
                    sheet.isSheet && parent.sheets.count == 1 && sheet.orderedFront;
    [parent endSheet:sheet returnCode:42];
    [parent endSheet:sheet returnCode:43];
    BOOL completed = response == 42 && completions == 1 && sheet.orderedOut &&
                     sheet.parentDetachedWhenOrderedOut && completionSawDetachedSheet &&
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
    NSTextField *field = [[NSTextField alloc] initWithFrame:NSZeroRect];
    EndEditingProbe *endEditingProbe = [[EndEditingProbe alloc] init];
    field.delegate = endEditingProbe;
    field.target = endEditingProbe;
    field.action = @selector(commitField:);
    FixtureFieldEditor *fieldEditor = [[FixtureFieldEditor alloc] init];
    fieldEditor.delegate = field;
    object_setIvar(editingWindow, editorSlot, fieldEditor);
    editingWindow.endedEditing = NO;
    [editingWindow endEditingFor:field];
    BOOL fieldCommitDelivered = editingWindow.endedEditing &&
        endEditingProbe.endCount == 1 && endEditingProbe.actionCount == 1 &&
        fieldEditor.unmarkCount == 1;
    editingWindow.endedEditing = NO;
    object_setIvar(editingWindow, editorSlot, [[NSObject alloc] init]);
    [editingWindow close];
    BOOL closeEndedEditing = editingWindow.endedEditing;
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
    SheetFixtureWindow *chainParent = [[SheetFixtureWindow alloc] init];
    SheetFixtureWindow *chainSheet = [[SheetFixtureWindow alloc] init];
    SheetFixtureWindow *chainChild = [[SheetFixtureWindow alloc] init];
    __block NSUInteger callbackOrder = 0;
    __block NSUInteger childCompletionOrder = 0;
    __block NSUInteger sheetCompletionOrder = 0;
    [chainParent beginSheet:chainSheet completionHandler:^(NSInteger value) {
        if (value == -1000)
            sheetCompletionOrder = ++callbackOrder;
    }];
    [chainSheet beginSheet:chainChild completionHandler:^(NSInteger value) {
        if (value == -1000)
            childCompletionOrder = ++callbackOrder;
    }];
    [chainSheet close];
    BOOL descendantSheetsCompleteFirst = childCompletionOrder == 1 &&
        sheetCompletionOrder == 2 && chainParent.attachedSheet == nil &&
        chainSheet.attachedSheet == nil && chainChild.sheetParent == nil;
    return stableHoverAvoidsRedraw && movingAcrossButtonsRedraws &&
        leavingWindowClearsHover && pressDoesNotActivate && releaseOutsideDoesNotActivate &&
        allTitlebarButtonsActivateOnMatchingRelease && attached && completed &&
        editingEnded && unrelatedEditorPreserved && fieldCommitDelivered &&
        closeEndedEditing &&
        parentCloseEndedSheet && closedParentRejectedSheet &&
        sheetCloseFinishedParentState && descendantSheetsCompleteFirst ? 0 : 1;
}
