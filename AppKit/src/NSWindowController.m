// SPDX-License-Identifier: MIT
#import <AppKit/NSWindowController.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSViewController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSBundle.h>
#import <Foundation/NSException.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char PearsWindowControllerContentViewControllerKey;

@implementation NSWindowController

+ (instancetype)windowControllerWithContentViewController:(NSViewController *)controller
{
    NSWindowController *windowController = [[self alloc] init];
    if (windowController != nil)
        windowController.contentViewController = controller;
    return windowController;
}

- (instancetype)init
{
    return [self initWithWindow:nil];
}

- (instancetype)initWithWindow:(NSWindow *)window
{
    self = [super init];
    if (self != nil) {
        _wcFlags.shouldCascade = 1;
        // Use the same attachment path as a window assigned after
        // initialization so the window/controller relationship is symmetric.
        [self setWindow:window];
    }
    return self;
}

- (instancetype)initWithWindowNibName:(NSString *)name
{
    return [self initWithWindowNibName:name owner:self];
}

- (instancetype)initWithWindowNibName:(NSString *)name owner:(id)owner
{
    self = [self initWithWindow:nil];
    if (self != nil) {
        _windowNibName = [name copy];
        _owner = owner;
    }
    return self;
}

- (instancetype)initWithWindowNibPath:(NSString *)path owner:(id)owner
{
    self = [self initWithWindowNibName:path owner:owner];
    if (self != nil)
        _wcFlags.nibNameIsPath = 1;
    return self;
}

- (NSWindow *)window
{
    if (_window == nil)
        [self loadWindow];
    return _window;
}

- (NSWindow *)windowIfLoaded { return _window; }
- (BOOL)isWindowLoaded { return _window != nil; }
- (NSString *)windowNibName { return _windowNibName; }
- (NSArray *)topLevelObjects { return _topLevelObjects; }
- (void)setTopLevelObjects:(NSArray *)objects
{
    _topLevelObjects = objects;
}
- (NSString *)windowNibPath
{
    return _wcFlags.nibNameIsPath ? _windowNibName : nil;
}
- (id)owner { return _owner; }

- (void)setWindow:(NSWindow *)window
{
    if (_window == window)
        return;
    NSWindow *previousWindow = _window;
    id document = _document;
    _window = window;
    SEL setWindowControllerSelector = sel_registerName("setWindowController:");
    if ([previousWindow respondsToSelector:setWindowControllerSelector])
        ((void (*)(id, SEL, id))objc_msgSend)(previousWindow,
            setWindowControllerSelector, nil);
    if (window != nil && [window respondsToSelector:setWindowControllerSelector])
        ((void (*)(id, SEL, id))objc_msgSend)(window,
            setWindowControllerSelector, self);
    if (document != nil) {
        SEL setDocumentWindowSelector = sel_registerName("setWindow:");
        if ([document respondsToSelector:setDocumentWindowSelector])
            ((void (*)(id, SEL, id))objc_msgSend)(document,
                setDocumentWindowSelector, window);
        if (window == nil) {
            SEL removeControllerSelector =
                sel_registerName("removeWindowController:");
            if ([document respondsToSelector:removeControllerSelector])
                ((void (*)(id, SEL, id))objc_msgSend)(
                    document, removeControllerSelector, self);
        }
    }
    if (_window != nil && _frameAutosaveName != nil) {
        SEL setter = sel_registerName("setFrameAutosaveName:");
        if ([_window respondsToSelector:setter])
            ((BOOL (*)(id, SEL, id))objc_msgSend)(_window, setter,
                                                   _frameAutosaveName);
    }
    if (_window != nil && self.contentViewController != nil)
        _window.contentView = self.contentViewController.view;
}

- (NSViewController *)contentViewController
{
    return objc_getAssociatedObject(self, &PearsWindowControllerContentViewControllerKey);
}

- (void)setContentViewController:(NSViewController *)controller
{
    objc_setAssociatedObject(self, &PearsWindowControllerContentViewControllerKey,
                             controller, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (_window != nil)
        _window.contentView = controller.view;
}

- (void)loadWindow
{
    if (_window != nil || _wcFlags.isLoadingNib)
        return;
    _wcFlags.isLoadingNib = 1;
    if (!_wcFlags.sentWindowWillLoad) {
        _wcFlags.sentWindowWillLoad = 1;
        [self windowWillLoad];
    }
    NSWindow *loadedWindow = _window;
    NSArray *loadedObjects = nil;
    if (loadedWindow == nil && _windowNibName != nil) {
        // NSNib is intentionally resolved dynamically: Foundation/AppKit
        // builds may provide either the modern NSNib or legacy NSBundle API.
        Class nibClass = NSClassFromString(@"NSNib");
        id nib = nil;
        if (nibClass != Nil) {
            id allocatedNib = ((id (*)(id, SEL))objc_msgSend)(
                nibClass, sel_registerName("alloc"));
            if (_wcFlags.nibNameIsPath) {
                SEL pathSelector = sel_registerName("initWithContentsOfURL:");
                if ([allocatedNib respondsToSelector:pathSelector])
                    nib = ((id (*)(id, SEL, id))objc_msgSend)(allocatedNib,
                        pathSelector, [NSURL fileURLWithPath:_windowNibName]);
            } else {
                SEL initSelector = sel_registerName("initWithNibNamed:bundle:");
                if ([allocatedNib respondsToSelector:initSelector]) {
                    id owner = _owner ?: self;
                    NSBundle *ownerBundle = [NSBundle bundleForClass:[owner class]];
                    nib = ((id (*)(id, SEL, id, id))objc_msgSend)(
                        allocatedNib, initSelector, _windowNibName, ownerBundle);
                    if (nib == nil && ownerBundle != [NSBundle mainBundle]) {
                        allocatedNib = ((id (*)(id, SEL))objc_msgSend)(
                            nibClass, sel_registerName("alloc"));
                        nib = ((id (*)(id, SEL, id, id))objc_msgSend)(
                            allocatedNib, initSelector, _windowNibName,
                            [NSBundle mainBundle]);
                    }
                }
            }
        }
        if (nib != nil) {
            SEL instantiateSelector =
                sel_registerName("instantiateWithOwner:topLevelObjects:");
            if ([nib respondsToSelector:instantiateSelector]) {
                NSArray *objects = nil;
                BOOL success = NO;
                @try {
                    success = ((BOOL (*)(id, SEL, id, id *))objc_msgSend)(
                        nib, instantiateSelector, _owner ?: self, &objects);
                } @catch (NSException *exception) {
                    (void)exception;
                    success = NO;
                }
                if (success && [objects isKindOfClass:[NSArray class]])
                    loadedObjects = objects;
            } else {
                SEL legacySelector =
                    sel_registerName("instantiateNibWithOwner:topLevelObjects:");
                if ([nib respondsToSelector:legacySelector]) {
                    NSArray *objects = nil;
                    BOOL success = NO;
                    @try {
                        success = ((BOOL (*)(id, SEL, id, id *))objc_msgSend)(
                            nib, legacySelector, _owner ?: self, &objects);
                    } @catch (NSException *exception) {
                        (void)exception;
                        success = NO;
                    }
                    if (success && [objects isKindOfClass:[NSArray class]])
                        loadedObjects = objects;
                }
            }
        }
        for (id object in loadedObjects) {
            if ([object isKindOfClass:[NSWindow class]]) {
                loadedWindow = object;
                break;
            }
        }
    }
    if (loadedWindow == nil)
        loadedWindow = [[NSWindow alloc] initWithContentRect:NSZeroRect
            styleMask:0 backing:2 defer:NO];
    if (loadedWindow == nil) {
        _wcFlags.isLoadingNib = 0;
        return;
    }
    // Nib outlets and connections can assign the controller's window while
    // instantiateWithOwner: is running. Prefer that connected instance.
    if (_window != nil)
        loadedWindow = _window;
    // Route the loaded window through the public attachment path so state
    // configured before loading (notably frame autosave) is applied uniformly.
    [self setWindow:loadedWindow];
    if (loadedObjects != nil)
        _topLevelObjects = [loadedObjects copy];
    else if (_topLevelObjects == nil)
        _topLevelObjects = @[loadedWindow];
    if (self.contentViewController != nil)
        _window.contentView = self.contentViewController.view;
    _wcFlags.nibIsLoaded = 1;
    _wcFlags.isLoadingNib = 0;
    [self windowDidLoad];
}

- (void)windowWillLoad {}

- (void)windowDidLoad {}

- (void)showWindow:(id)sender
{
    [[self window] makeKeyAndOrderFront:sender];
}

- (void)close
{
    NSWindow *window = _window;
    id document = _document;
    if (_wcFlags.shouldCloseDocument && document != nil) {
        SEL closeSelector = sel_registerName("close");
        if ([document respondsToSelector:closeSelector]) {
            ((void (*)(id, SEL))objc_msgSend)(document, closeSelector);
            return;
        }
    }
    if (window != nil) {
        [window close];
        return;
    }

    // Tahoe resolves the lazy window property when close is sent before the
    // controller has loaded a window. The close request applies to a window
    // already present in _window; it does not close one just loaded.
    (void)self.window;
}

- (NSString *)windowFrameAutosaveName { return _frameAutosaveName; }
- (void)setWindowFrameAutosaveName:(NSString *)name
{
    _frameAutosaveName = [name copy];
    if (_window != nil && _frameAutosaveName != nil) {
        // Tahoe registers non-nil names with an already attached window.
        SEL setter = sel_registerName("setFrameAutosaveName:");
        if ([_window respondsToSelector:setter])
            (void)((BOOL (*)(id, SEL, id))objc_msgSend)(
                _window, setter, _frameAutosaveName);
    }
}
- (BOOL)shouldCascadeWindows { return _wcFlags.shouldCascade; }
- (void)setShouldCascadeWindows:(BOOL)value { _wcFlags.shouldCascade = value; }
- (BOOL)shouldCloseDocument { return _wcFlags.shouldCloseDocument; }
- (void)setShouldCloseDocument:(BOOL)value { _wcFlags.shouldCloseDocument = value; }
- (NSDocument *)document { return _document; }
- (void)setDocument:(NSDocument *)document
{
    if (_document == document)
        return;

    NSWindow *window = _window;
    id previousDocument = _document;
    _document = document;
    if (previousDocument != nil) {
        SEL setWindowSelector = sel_registerName("setWindow:");
        if ([previousDocument respondsToSelector:setWindowSelector])
            ((void (*)(id, SEL, id))objc_msgSend)(previousDocument,
                                                   setWindowSelector, nil);
        SEL removeControllerSelector =
            sel_registerName("removeWindowController:");
        if ([previousDocument respondsToSelector:removeControllerSelector])
            ((void (*)(id, SEL, id))objc_msgSend)(previousDocument,
                                                   removeControllerSelector,
                                                   self);
    }
    if (document == nil) {
        // Tahoe clears the window's edited state when it detaches a document.
        SEL setEditedSelector = sel_registerName("setDocumentEdited:");
        if ([window respondsToSelector:setEditedSelector])
            ((void (*)(id, SEL, BOOL))objc_msgSend)(window, setEditedSelector,
                                                     NO);
        return;
    }

    SEL setWindowSelector = sel_registerName("setWindow:");
    id documentObject = document;
    if ([documentObject respondsToSelector:setWindowSelector])
        ((void (*)(id, SEL, id))objc_msgSend)(document, setWindowSelector,
                                               window);

    SEL isEditedSelector = sel_registerName("isDocumentEdited");
    SEL setWindowEditedSelector = sel_registerName("setDocumentEdited:");
    if ([documentObject respondsToSelector:isEditedSelector] &&
        [window respondsToSelector:setWindowEditedSelector]) {
        BOOL edited =
            ((BOOL (*)(id, SEL))objc_msgSend)(document, isEditedSelector);
        ((void (*)(id, SEL, BOOL))objc_msgSend)(window, setWindowEditedSelector,
                                                 edited);
    }

    SEL addControllerSelector =
        sel_registerName("addWindowController:");
    if ([documentObject respondsToSelector:addControllerSelector])
        ((void (*)(id, SEL, id))objc_msgSend)(document, addControllerSelector,
                                               self);
}

- (void)prepareForSegue:(id)segue sender:(id)sender
{
    if (segue == nil)
        return;
    SEL identifierSelector = sel_registerName("identifier");
    id identifier = [segue respondsToSelector:identifierSelector] ?
        ((id (*)(id, SEL))objc_msgSend)(segue, identifierSelector) : nil;
    SEL sourceSelector = sel_registerName("sourceController");
    id source = [segue respondsToSelector:sourceSelector] ?
        ((id (*)(id, SEL))objc_msgSend)(segue, sourceSelector) : nil;
    SEL destinationSelector = sel_registerName("destinationController");
    id destination = [segue respondsToSelector:destinationSelector] ?
        ((id (*)(id, SEL))objc_msgSend)(segue, destinationSelector) : nil;
    (void)identifier;
    (void)source;
    (void)destination;
    (void)sender;
}

- (BOOL)shouldPerformSegueWithIdentifier:(NSString *)identifier
                                  sender:(id)sender
{
    (void)identifier;
    (void)sender;
    return YES;
}

- (void)performSegueWithIdentifier:(NSString *)identifier sender:(id)sender
{
    if (identifier.length == 0)
        return;
    SEL storyboardSelector = sel_registerName("storyboard");
    id storyboard = [self respondsToSelector:storyboardSelector] ?
        ((id (*)(id, SEL))objc_msgSend)(self, storyboardSelector) : nil;
    SEL segueSelector = sel_registerName("segueWithIdentifier:sender:");
    if (storyboard == nil || ![storyboard respondsToSelector:segueSelector])
        return;
    id segue = ((id (*)(id, SEL, id, id))objc_msgSend)(
        storyboard, segueSelector, identifier, sender);
    if (segue == nil)
        return;
    SEL identifierSetter = sel_registerName("setIdentifier:");
    if ([segue respondsToSelector:identifierSetter])
        ((void (*)(id, SEL, id))objc_msgSend)(segue, identifierSetter, identifier);
    SEL senderSetter = sel_registerName("setSender:");
    if ([segue respondsToSelector:senderSetter])
        ((void (*)(id, SEL, id))objc_msgSend)(segue, senderSetter, sender);
    SEL shouldPerformSelector =
        @selector(shouldPerformSegueWithIdentifier:sender:);
    if ([self respondsToSelector:shouldPerformSelector] &&
        ![self shouldPerformSegueWithIdentifier:identifier sender:sender])
        return;
    [self prepareForSegue:segue sender:sender];
    SEL performSelector = sel_registerName("perform");
    if ([segue respondsToSelector:performSelector])
        ((void (*)(id, SEL))objc_msgSend)(segue, performSelector);
}

- (void)setDocumentEdited:(BOOL)edited
{
    NSWindow *window = _window;
    if (window == nil || _document == nil)
        return;

    SEL editedSelector = sel_registerName("isDocumentEdited");
    SEL setEditedSelector = sel_registerName("setDocumentEdited:");
    id document = _document;
    if ([document respondsToSelector:editedSelector]) {
        BOOL currentValue =
            ((BOOL (*)(id, SEL))objc_msgSend)(document, editedSelector);
        if (currentValue == edited)
            return;
    }
    if ([document respondsToSelector:setEditedSelector])
        ((void (*)(id, SEL, BOOL))objc_msgSend)(document, setEditedSelector,
                                                 edited);
}

- (NSString *)windowTitleForDocumentDisplayName:(NSString *)displayName
{
    return displayName;
}

- (void)synchronizeWindowTitleWithDocumentName
{
    id document = _document;
    NSWindow *window = _window;
    if (document == nil || window == nil)
        return;

    SEL displayNameSelector = sel_registerName("displayName");
    SEL titleForNameSelector =
        sel_registerName("windowTitleForDocumentDisplayName:");
    SEL setTitleSelector = sel_registerName("setTitle:");
    if (![document respondsToSelector:displayNameSelector] ||
        ![self respondsToSelector:titleForNameSelector])
        return;

    id displayName =
        ((id (*)(id, SEL))objc_msgSend)(document, displayNameSelector);
    id title = ((id (*)(id, SEL, id))objc_msgSend)(self, titleForNameSelector,
                                                    displayName);
    if ([window respondsToSelector:setTitleSelector])
        ((void (*)(id, SEL, id))objc_msgSend)(window, setTitleSelector, title);
}

@end
