// SPDX-License-Identifier: MIT
#import <AppKit/NSAlertController.h>
#import <AppKit/NSAlertAction.h>
#import <AppKit/NSAlert.h>
#import <AppKit/NSButton.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableSet.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char NSAlertControllerResponseKey;

static NSMutableSet *NSAlertControllerSuppressedIDs(void)
{
    static NSMutableSet *identifiers;
    @synchronized ([NSAlertController class]) {
        if (identifiers == nil)
            identifiers = [[NSMutableSet alloc] init];
    }
    return identifiers;
}

@implementation NSAlertController

+ (instancetype)alertControllerWithTitle:(NSString *)title message:(NSString *)message
                          preferredStyle:(long long)style
{
    NSAlertController *controller = [[self alloc] init];
    controller.title = title;
    controller.message = message;
    controller.preferredStyle = style;
    return controller;
}

+ (void)resetSuppressedAlertControllers
{
    @synchronized (self) { [NSAlertControllerSuppressedIDs() removeAllObjects]; }
}

+ (void)resetSuppressedAlertControllerWithIdentifier:(NSString *)identifier
{
    if (identifier == nil)
        return;
    @synchronized (self) { [NSAlertControllerSuppressedIDs() removeObject:identifier]; }
}

+ (signed char)shouldSuppressAlertControllerWithIdentifier:(NSString *)identifier
{
    if (identifier.length == 0)
        return NO;
    @synchronized (self) { return [NSAlertControllerSuppressedIDs() containsObject:identifier]; }
}

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _actions = [[NSMutableArray alloc] init];
        _textFields = [[NSMutableArray alloc] init];
    }
    return self;
}

- (void)addAction:(NSAlertAction *)action
{
    if (action != nil) {
        [NSAlertAction _validateTitle:action.title style:action.style];
        [_actions addObject:action];
        if (_alert != nil)
            [action _configureButton:[_alert addButtonWithTitle:action.title ?: @""]];
    }
}

- (id)addTextFieldWithTitle:(NSString *)title configurationHandler:(id)handler
{
    NSAlert *alert = self.alert;
    SEL selector = @selector(addTextFieldWithTitle:);
    if (![alert respondsToSelector:selector])
        return nil;
    id (*addField)(id, SEL, id) = (id (*)(id, SEL, id))objc_msgSend;
    id field = addField(alert, selector, title ?: @"");
    if (field == nil)
        return nil;
    if (handler != nil)
        ((void (^)(id))handler)(field);
    [_textFields addObject:field];
    return field;
}

- (id)addSecureTextFieldWithTitle:(NSString *)title configurationHandler:(id)handler
{
    NSAlert *alert = self.alert;
    SEL selector = @selector(addSecureTextFieldWithTitle:);
    if (![alert respondsToSelector:selector])
        return nil;
    id (*addField)(id, SEL, id) = (id (*)(id, SEL, id))objc_msgSend;
    id field = addField(alert, selector, title ?: @"");
    if (field == nil)
        return nil;
    if (handler != nil)
        ((void (^)(id))handler)(field);
    [_textFields addObject:field];
    return field;
}

- (void)_configureAlert:(NSAlert *)alert
{
    alert.messageText = self.title ?: @"";
    alert.informativeText = self.message ?: @"";
    alert.icon = self.image;
    [alert _setPresentationStyle:(unsigned long long)_preferredStyle];
    // preferredStyle is deliberately not mapped onto alertStyle: the latter
    // controls warning/critical iconography and is a separate public enum.
    alert.showsHelp = self.helpHandler != nil;
    alert.delegate = self;
    alert.showsSuppressionButton = self.showsSuppressionButton;
    if (alert.suppressionButton != nil) {
        alert.suppressionButton.title = self.suppressionText ?: @"";
        alert.suppressionButton.state = _suppressedButtonState;
    }
    while (alert.buttons.count < _actions.count) {
        NSUInteger index = alert.buttons.count;
        NSAlertAction *action = _actions[index];
        [action _configureButton:[alert addButtonWithTitle:action.title ?: @""]];
    }
}

- (NSAlert *)_newAlert
{
    NSAlert *alert = [[NSAlert alloc] init];
    [self _configureAlert:alert];
    return alert;
}

- (void)_show
{
    if (self.isSuppressed)
        return;
    NSAlert *alert = self.alert;
    [alert beginSheetModalForWindow:nil completionHandler:^(long long response) {
        objc_setAssociatedObject(self, &NSAlertControllerResponseKey, @(response),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        // NSAlertAction configuration must not replace NSAlert's button target:
        // the controller invokes the matching action after the alert closes.
        [[self _actionForModalResponse:response] _fireOffAction];
    }];
}

- (void)beginModalForParentWindow:(NSWindow *)window
{
    if (window == nil)
        return;
    NSAlert *alert = self.alert;
    [alert beginSheetModalForWindow:window completionHandler:^(long long response) {
        objc_setAssociatedObject(self, &NSAlertControllerResponseKey, @(response),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        NSAlertAction *action = [self _actionForModalResponse:response];
        [action _fireOffAction];
    }];
}

- (void)dismiss
{
    NSAlert *alert = self.alert;
    [alert.window orderOut:nil];
}

- (signed char)alertShowHelp:(id)help
{
    (void)help;
    id handler = self.helpHandler;
    if (handler == nil)
        return NO;
    ((void (^)(NSAlertController *))handler)(self);
    return YES;
}

- (id)_actionForModalResponse:(long long)response
{
    long long index = response - NSAlertFirstButtonReturn;
    if (index < 0 || (unsigned long long)index >= _actions.count)
        return nil;
    return _actions[(NSUInteger)index];
}

- (NSAlert *)alert
{
    NSAlert *alert = _alert;
    if (alert == nil) {
        alert = [self _newAlert];
        _alert = alert;
    }
    return alert;
}

- (NSArray *)actions { return [_actions copy]; }
- (NSArray *)textFields { return [_textFields copy]; }
- (NSString *)identifier { return _identifier; }
- (void)setIdentifier:(NSString *)value { _identifier = [value copy]; }
- (NSString *)title { return _title; }
- (void)setTitle:(NSString *)value { _title = [value copy]; if (_alert) [self _configureAlert:_alert]; }
- (NSString *)message { return _message; }
- (void)setMessage:(NSString *)value { _message = [value copy]; if (_alert) [self _configureAlert:_alert]; }
- (NSString *)informativeText { return self.message; }
- (void)setInformativeText:(NSString *)value { self.message = value; }
- (NSString *)messageText { return self.title; }
- (void)setMessageText:(NSString *)value { self.title = value; }
- (NSImage *)image { return _image; }
- (void)setImage:(NSImage *)value { _image = value; if (_alert) _alert.icon = value; }
- (long long)preferredStyle { return _preferredStyle; }
- (void)setPreferredStyle:(long long)value
{
    _preferredStyle = value == NSAlertControllerStyleActionSheet ?
        NSAlertControllerStyleActionSheet : NSAlertControllerStyleAlert;
    if (_alert != nil)
        [self _configureAlert:_alert];
}
- (long long)suppressedButtonState { return _suppressedButtonState; }
- (void)setSuppressedButtonState:(long long)value
{
    _suppressedButtonState = value;
    if (_alert.suppressionButton != nil)
        _alert.suppressionButton.state = value;
}
- (id)helpHandler { return _helpHandler; }
- (void)setHelpHandler:(id)value { _helpHandler = [value copy]; }
- (signed char)showsSuppressionButton { return _showsSuppressionButton; }
- (void)setShowsSuppressionButton:(signed char)value { _showsSuppressionButton = value != 0; if (_alert) _alert.showsSuppressionButton = value; }
- (NSString *)suppressionText { return _suppressionText; }
- (void)setSuppressionText:(NSString *)value
{
    _suppressionText = [value copy];
    if (_alert.suppressionButton != nil)
        _alert.suppressionButton.title = _suppressionText ?: @"";
}
- (signed char)isSuppressed { return [[self class] shouldSuppressAlertControllerWithIdentifier:_identifier]; }
- (void)setSuppressed:(signed char)value
{
    if (_identifier.length == 0)
        return;
    @synchronized ([self class]) {
        if (value)
            [NSAlertControllerSuppressedIDs() addObject:_identifier];
        else
            [NSAlertControllerSuppressedIDs() removeObject:_identifier];
    }
}

@end
