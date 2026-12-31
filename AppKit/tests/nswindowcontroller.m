// SPDX-License-Identifier: MIT
// Exercise the bounded in-memory window-controller model.
#import <AppKit/NSWindowController.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSViewController.h>
#import <Foundation/NSArray.h>

@interface NSWindowController (TopLevelObjectsTesting)
@property (nonatomic, retain) NSArray *topLevelObjects;
@end

@interface NSWindow (NSWindowControllerAutosaveTesting)
- (BOOL)setFrameAutosaveName:(NSString *)name;
- (void)setDocumentEdited:(BOOL)edited;
- (BOOL)isDocumentEdited;
@end

@interface CountingWindowController : NSWindowController {
    unsigned int _loadAttempts;
    unsigned int _willLoadCalls;
    unsigned int _didLoadCalls;
    BOOL _recursiveWindowAccessReturnedNil;
}
@property (readonly) unsigned int loadAttempts;
@property (readonly) unsigned int willLoadCalls;
@property (readonly) unsigned int didLoadCalls;
@property (readonly) BOOL recursiveWindowAccessReturnedNil;
- (void)loadWindow;
- (void)windowDidLoad;
@end

@interface PreconfiguredWindowController : NSWindowController
@end

@interface AutosaveProbeWindow : NSWindow {
    NSString *_observedAutosaveName;
    unsigned int _autosaveCalls;
}
@property (readonly, copy) NSString *observedAutosaveName;
@property (readonly) unsigned int autosaveCalls;
@end

@implementation AutosaveProbeWindow
- (NSString *)observedAutosaveName { return _observedAutosaveName; }
- (unsigned int)autosaveCalls { return _autosaveCalls; }
- (BOOL)setFrameAutosaveName:(NSString *)name
{
    _autosaveCalls++;
    _observedAutosaveName = [name copy];
    return YES;
}
@end

@implementation PreconfiguredWindowController
- (void)windowWillLoad
{
    self.window = [[AutosaveProbeWindow alloc] initWithContentRect:NSZeroRect
        styleMask:0 backing:0 defer:NO];
}
@end

@interface CloseProbeWindow : NSWindow
@property unsigned int closeCalls;
@end

@interface WindowControllerOwnershipProbe : NSWindow {
    NSWindowController *_observedController;
    unsigned int _ownershipAssignments;
}
@property (readonly) NSWindowController *observedController;
@property (readonly) unsigned int ownershipAssignments;
- (void)setWindowController:(NSWindowController *)controller;
@end

@interface DocumentEditedProbe : NSObject {
    BOOL _documentEdited;
    unsigned int _setCalls;
}
@property (readonly) BOOL documentEdited;
@property (readonly) unsigned int setCalls;
- (void)setDocumentEdited:(BOOL)edited;
@end

@interface DocumentCloseProbe : NSObject {
    unsigned int _closeCalls;
}
@property (readonly) unsigned int closeCalls;
- (void)close;
@end

@implementation DocumentCloseProbe
- (unsigned int)closeCalls { return _closeCalls; }
- (void)close { _closeCalls++; }
@end

@implementation DocumentEditedProbe
- (BOOL)documentEdited { return _documentEdited; }
- (unsigned int)setCalls { return _setCalls; }
- (void)setDocumentEdited:(BOOL)edited
{
    _documentEdited = edited;
    _setCalls++;
}
@end

@interface DocumentAttachmentProbe : NSObject {
    NSWindow *_attachedWindow;
    NSWindowController *_attachedController;
    BOOL _documentEdited;
    unsigned int _windowAssignments;
    unsigned int _controllerAssignments;
}
@property (readonly) NSWindow *attachedWindow;
@property (readonly) NSWindowController *attachedController;
@property (readonly) unsigned int windowAssignments;
@property (readonly) unsigned int controllerAssignments;
@property (nonatomic) BOOL documentEdited;
- (BOOL)isDocumentEdited;
- (void)setWindow:(NSWindow *)window;
- (void)addWindowController:(NSWindowController *)controller;
@end

@implementation DocumentAttachmentProbe
- (NSWindow *)attachedWindow { return _attachedWindow; }
- (NSWindowController *)attachedController { return _attachedController; }
- (unsigned int)windowAssignments { return _windowAssignments; }
- (unsigned int)controllerAssignments { return _controllerAssignments; }
- (BOOL)isDocumentEdited { return _documentEdited; }
- (void)setDocumentEdited:(BOOL)edited { _documentEdited = edited; }
- (void)setWindow:(NSWindow *)window
{
    _attachedWindow = window;
    _windowAssignments++;
}
- (void)addWindowController:(NSWindowController *)controller
{
    _attachedController = controller;
    _controllerAssignments++;
}
@end

@interface TitleDocumentProbe : NSObject
- (NSString *)displayName;
@end

@implementation TitleDocumentProbe
- (NSString *)displayName { return @"Report"; }
@end

@interface TitleWindowControllerProbe : NSWindowController
- (NSString *)windowTitleForDocumentDisplayName:(NSString *)name;
@end

@implementation TitleWindowControllerProbe
- (NSString *)windowTitleForDocumentDisplayName:(NSString *)name
{
    return [name stringByAppendingString:@" — Edited"];
}
@end

@implementation CloseProbeWindow
- (void)close
{
    self.closeCalls++;
}
@end

@implementation WindowControllerOwnershipProbe
- (NSWindowController *)observedController { return _observedController; }
- (unsigned int)ownershipAssignments { return _ownershipAssignments; }
- (void)setWindowController:(NSWindowController *)controller
{
    _observedController = controller;
    _ownershipAssignments++;
}
@end

@implementation CountingWindowController
- (unsigned int)loadAttempts { return _loadAttempts; }
- (unsigned int)willLoadCalls { return _willLoadCalls; }
- (unsigned int)didLoadCalls { return _didLoadCalls; }
- (void)loadWindow
{
    _loadAttempts++;
    [super loadWindow];
}
- (void)windowDidLoad { _didLoadCalls++; }
- (void)windowWillLoad
{
    _willLoadCalls++;
    _recursiveWindowAccessReturnedNil = self.window == nil;
}
@end

int main(void)
{
    NSObject *nibOwner = [[NSObject alloc] init];
    NSWindowController *namedNibController =
        [[NSWindowController alloc] initWithWindowNibName:@"MainWindow"
            owner:nibOwner];
    if (![namedNibController.windowNibName isEqualToString:@"MainWindow"] ||
        namedNibController.windowNibPath != nil ||
        namedNibController.owner != nibOwner)
        return 15;

    NSWindowController *pathNibController =
        [[NSWindowController alloc] initWithWindowNibPath:@"Views/MainWindow"
            owner:nibOwner];
    if (![pathNibController.windowNibPath isEqualToString:@"Views/MainWindow"] ||
        ![pathNibController.windowNibName isEqualToString:@"Views/MainWindow"] ||
        pathNibController.owner != nibOwner)
        return 16;

    CountingWindowController *counting =
        [[CountingWindowController alloc] initWithWindow:nil];
    [counting close];
    if (!counting.isWindowLoaded || counting.loadAttempts != 2 ||
        counting.willLoadCalls != 1 || counting.didLoadCalls != 1)
        return 1;
    NSWindow *loadedOnce = counting.window;
    if (loadedOnce == nil || counting.loadAttempts != 2 ||
        counting.willLoadCalls != 1 || counting.didLoadCalls != 1 ||
        !counting.recursiveWindowAccessReturnedNil ||
        counting.windowIfLoaded != loadedOnce)
        return 2;
    if (counting.window != loadedOnce || counting.loadAttempts != 2 ||
        counting.willLoadCalls != 1 || counting.didLoadCalls != 1)
        return 3;

    NSWindowController *controller =
        [[NSWindowController alloc] initWithWindow:nil];
    if (controller == nil || controller.isWindowLoaded ||
        controller.windowIfLoaded != nil)
        return 4;

    NSObject *topLevelObject = [[NSObject alloc] init];
    __weak NSObject *weakTopLevelObject = topLevelObject;
    controller.topLevelObjects = @[topLevelObject];
    topLevelObject = nil;
    (void)controller.window;
    if (weakTopLevelObject == nil ||
        controller.topLevelObjects.count != 1 ||
        controller.topLevelObjects.firstObject != weakTopLevelObject)
        return 20;

    NSViewController *content = [[NSViewController alloc] init];
    controller.contentViewController = content;
    NSWindow *window = controller.window;
    if (window == nil || !controller.isWindowLoaded ||
        window.contentView != content.view)
        return 5;

    NSWindow *replacement =
        [[NSWindow alloc] initWithContentRect:NSZeroRect
            styleMask:0 backing:0 defer:NO];
    controller.window = replacement;
    if (controller.windowIfLoaded != replacement ||
        replacement.contentView != content.view)
        return 6;

    WindowControllerOwnershipProbe *ownedWindow =
        [[WindowControllerOwnershipProbe alloc] initWithContentRect:NSZeroRect
            styleMask:0 backing:0 defer:NO];
    NSWindowController *initiallyOwnedController =
        [[NSWindowController alloc] initWithWindow:ownedWindow];
    if (ownedWindow.observedController != initiallyOwnedController ||
        ownedWindow.ownershipAssignments != 1)
        return 30;
    initiallyOwnedController.window = nil;
    if (ownedWindow.observedController != nil ||
        ownedWindow.ownershipAssignments != 2)
        return 31;

    controller.window = ownedWindow;
    if (ownedWindow.observedController != controller ||
        ownedWindow.ownershipAssignments != 1)
        return 27;
    controller.window = replacement;
    if (ownedWindow.observedController != nil ||
        ownedWindow.ownershipAssignments != 2)
        return 28;

    controller.contentViewController = nil;
    if (replacement.contentView != nil)
        return 7;
    controller.contentViewController = content;
    if (replacement.contentView != content.view)
        return 8;

    NSWindowController *preconfiguredAutosaveController =
        [[NSWindowController alloc] initWithWindow:nil];
    preconfiguredAutosaveController.windowFrameAutosaveName = @"Preconfigured";
    AutosaveProbeWindow *preconfiguredAutosaveWindow =
        [[AutosaveProbeWindow alloc] initWithContentRect:NSZeroRect
            styleMask:0 backing:0 defer:NO];
    preconfiguredAutosaveController.window = preconfiguredAutosaveWindow;
    if (preconfiguredAutosaveWindow.autosaveCalls != 1 ||
        ![preconfiguredAutosaveWindow.observedAutosaveName
            isEqualToString:@"Preconfigured"])
        return 23;

    PreconfiguredWindowController *autosaveDuringLoad =
        [[PreconfiguredWindowController alloc] initWithWindow:nil];
    autosaveDuringLoad.windowFrameAutosaveName = @"DuringLoad";
    NSWindow *autosaveDuringLoadWindow = autosaveDuringLoad.window;
    if (![autosaveDuringLoadWindow
            isKindOfClass:[AutosaveProbeWindow class]] ||
        ((AutosaveProbeWindow *)autosaveDuringLoadWindow).autosaveCalls != 1 ||
        ![((AutosaveProbeWindow *)autosaveDuringLoadWindow).observedAutosaveName
            isEqualToString:@"DuringLoad"] ||
        autosaveDuringLoad.topLevelObjects.firstObject !=
            autosaveDuringLoadWindow)
        return 26;

    CloseProbeWindow *closeProbe =
        [[CloseProbeWindow alloc] initWithContentRect:NSZeroRect
            styleMask:0 backing:0 defer:NO];
    controller.window = closeProbe;
    [controller close];
    if (closeProbe.closeCalls != 1)
        return 9;

    DocumentCloseProbe *documentCloseProbe =
        [[DocumentCloseProbe alloc] init];
    NSWindowController *documentCloseController =
        [[NSWindowController alloc] initWithWindow:closeProbe];
    documentCloseController.document = (NSDocument *)documentCloseProbe;
    documentCloseController.shouldCloseDocument = YES;
    [documentCloseController close];
    if (documentCloseProbe.closeCalls != 1 || closeProbe.closeCalls != 1)
        return 24;
    documentCloseController.shouldCloseDocument = NO;
    [documentCloseController close];
    if (documentCloseProbe.closeCalls != 1 || closeProbe.closeCalls != 2)
        return 25;

    controller.windowFrameAutosaveName = @"Main";
    controller.shouldCascadeWindows = NO;
    if (![controller.windowFrameAutosaveName isEqualToString:@"Main"] ||
        controller.shouldCascadeWindows)
        return 10;

    AutosaveProbeWindow *autosaveWindow =
        [[AutosaveProbeWindow alloc] initWithContentRect:NSZeroRect
            styleMask:0 backing:0 defer:NO];
    NSWindowController *autosaveController =
        [[NSWindowController alloc] initWithWindow:autosaveWindow];
    autosaveController.windowFrameAutosaveName = @"Initial";
    if (autosaveWindow.autosaveCalls != 1 ||
        ![autosaveWindow.observedAutosaveName isEqualToString:@"Initial"])
        return 11;
    autosaveController.windowFrameAutosaveName = nil;
    if (autosaveWindow.autosaveCalls != 1 ||
        autosaveWindow.observedAutosaveName == nil ||
        autosaveController.windowFrameAutosaveName != nil)
        return 12;

    NSWindowController *lazyAutosaveController =
        [[NSWindowController alloc] initWithWindow:nil];
    lazyAutosaveController.windowFrameAutosaveName = @"BeforeLoad";
    AutosaveProbeWindow *lazyAutosaveWindow =
        [[AutosaveProbeWindow alloc] initWithContentRect:NSZeroRect
            styleMask:0 backing:0 defer:NO];
    lazyAutosaveController.window = lazyAutosaveWindow;
    if (lazyAutosaveWindow.autosaveCalls != 0)
        return 13;
    lazyAutosaveController.windowFrameAutosaveName = @"AfterLoad";
    if (lazyAutosaveWindow.autosaveCalls != 1 ||
        ![lazyAutosaveWindow.observedAutosaveName isEqualToString:@"AfterLoad"])
        return 14;

    DocumentEditedProbe *document = [[DocumentEditedProbe alloc] init];
    NSWindowController *documentController =
        [[NSWindowController alloc] initWithWindow:replacement];
    documentController.document = (NSDocument *)document;
    [documentController setDocumentEdited:YES];
    if (!document.documentEdited || document.setCalls != 1)
        return 17;
    [documentController setDocumentEdited:YES];
    if (document.setCalls != 1)
        return 18;

    DocumentAttachmentProbe *attachment =
        [[DocumentAttachmentProbe alloc] init];
    attachment.documentEdited = YES;
    NSWindowController *attachmentController =
        [[NSWindowController alloc] initWithWindow:replacement];
    attachmentController.document = (NSDocument *)attachment;
    if (attachment.attachedWindow != replacement ||
        attachment.attachedController != attachmentController ||
        attachment.windowAssignments != 1 ||
        attachment.controllerAssignments != 1 ||
        !replacement.isDocumentEdited)
        return 21;
    NSWindow *reassociatedWindow =
        [[NSWindow alloc] initWithContentRect:NSZeroRect
            styleMask:0 backing:0 defer:NO];
    attachmentController.window = reassociatedWindow;
    if (attachment.attachedWindow != reassociatedWindow ||
        attachment.windowAssignments != 2)
        return 29;
    attachmentController.document = (NSDocument *)attachment;
    if (attachment.windowAssignments != 2 ||
        attachment.controllerAssignments != 1)
        return 22;

    TitleWindowControllerProbe *titleController =
        [[TitleWindowControllerProbe alloc] initWithWindow:replacement];
    titleController.document = (NSDocument *)[[TitleDocumentProbe alloc] init];
    [titleController synchronizeWindowTitleWithDocumentName];
    return [replacement.title isEqualToString:@"Report — Edited"] ? 0 : 19;
}
