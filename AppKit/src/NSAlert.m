// SPDX-License-Identifier: MIT
#import <AppKit/NSAlert.h>
#import <AppKit/NSButton.h>
#import <AppKit/NSTextField.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#include <stdarg.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char PearsAlertAttributedMessageKey;
static char PearsAlertAttributedInformativeKey;

@implementation NSAlert

+ (instancetype)alertWithError:(id)error
{
    NSAlert *alert = [[self alloc] init];
    SEL descriptionSelector = @selector(localizedDescription);
    if ([error respondsToSelector:descriptionSelector]) {
        NSString *(*getDescription)(id, SEL) =
            (NSString *(*)(id, SEL))objc_msgSend;
        alert.messageText = getDescription(error, descriptionSelector);
    }
    return alert;
}

+ (instancetype)alertWithMessageText:(NSString *)text
                        defaultButton:(NSString *)defaultButton
                      alternateButton:(NSString *)alternateButton
                          otherButton:(NSString *)otherButton
         informativeTextWithFormat:(NSString *)format, ...
{
    NSAlert *alert = [[self alloc] init];
    alert.messageText = text ?: @"";
    if (defaultButton != nil)
        [alert addButtonWithTitle:defaultButton];
    if (alternateButton != nil)
        [alert addButtonWithTitle:alternateButton];
    if (otherButton != nil)
        [alert addButtonWithTitle:otherButton];
    if (format != nil) {
        va_list arguments;
        va_start(arguments, format);
        NSString *formatted =
            [[NSString alloc] initWithFormat:format arguments:arguments];
        va_end(arguments);
        alert.informativeText = formatted;
    }
    return alert;
}

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _buttons = [[NSMutableArray alloc] init];
        _textFields = [[NSMutableArray alloc] init];
    }
    return self;
}

- (NSString *)messageText
{
    return _messageField.stringValue ?: @"";
}

- (void)setMessageText:(NSString *)text
{
    if (_messageField == nil)
        _messageField = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 0, 0)];
    _messageField.stringValue = text ?: @"";
    objc_setAssociatedObject(self, &PearsAlertAttributedMessageKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _layoutDone = 0;
}

- (NSString *)informativeText
{
    return _informationField.stringValue ?: @"";
}

- (void)setInformativeText:(NSString *)text
{
    if (_informationField == nil)
        _informationField = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 0, 0)];
    _informationField.stringValue = text ?: @"";
    objc_setAssociatedObject(self, &PearsAlertAttributedInformativeKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _layoutDone = 0;
}

- (NSArray *)buttons { return [_buttons copy]; }

- (NSButton *)addButtonWithTitle:(NSString *)title
{
    NSButton *button = [[NSButton alloc] initWithFrame:NSMakeRect(0, 0, 0, 0)];
    if (button == nil)
        return nil;
    button.title = title ?: @"";
    [_buttons addObject:button];
    if (_first == nil)
        _first = button;
    else if (_second == nil)
        _second = button;
    else if (_third == nil)
        _third = button;
    _layoutDone = 0;
    return button;
}

- (unsigned long long)alertStyle { return _alertStyle; }
- (void)setAlertStyle:(unsigned long long)value { _alertStyle = value; }
- (signed char)showsHelp { return _showsHelp; }
- (void)setShowsHelp:(signed char)value { _showsHelp = value != 0; }
- (NSString *)helpAnchor { return _helpAnchor; }
- (void)setHelpAnchor:(NSString *)value { _helpAnchor = [value copy]; }
- (id)delegate { return _delegate; }
- (void)setDelegate:(id)value { _delegate = value; }
- (NSView *)accessoryView { return _accessoryView; }
- (void)setAccessoryView:(NSView *)value
{
    _accessoryView = value;
    _layoutDone = 0;
}
- (signed char)showsSuppressionButton { return _showsSuppressionButton; }
- (void)setShowsSuppressionButton:(signed char)value
{
    _showsSuppressionButton = value != 0;
    if (_showsSuppressionButton && _suppressionButton == nil) {
        _suppressionButton = [[NSButton alloc] initWithFrame:NSMakeRect(0, 0, 0, 0)];
        _suppressionButton.title = @"";
    } else if (!_showsSuppressionButton) {
        _suppressionButton = nil;
    }
}
- (NSButton *)suppressionButton { return _suppressionButton; }
- (NSWindow *)window { return (NSWindow *)_panel; }

- (NSAttributedString *)attributedMessageText
{
    return objc_getAssociatedObject(self, &PearsAlertAttributedMessageKey);
}
- (void)setAttributedMessageText:(NSAttributedString *)value
{
    objc_setAssociatedObject(self, &PearsAlertAttributedMessageKey, value,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    if (_messageField == nil)
        _messageField = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 0, 0)];
    _messageField.stringValue = value.string ?: @"";
    _layoutDone = 0;
}
- (NSAttributedString *)attributedInformativeText
{
    return objc_getAssociatedObject(self, &PearsAlertAttributedInformativeKey);
}
- (void)setAttributedInformativeText:(NSAttributedString *)value
{
    objc_setAssociatedObject(self, &PearsAlertAttributedInformativeKey, value,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    if (_informationField == nil)
        _informationField = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 0, 0)];
    _informationField.stringValue = value.string ?: @"";
    _layoutDone = 0;
}

- (void)layout
{
    _layoutDone = 1;
}

- (long long)runModal
{
    // Modal presentation needs the application panel/event-loop bridge.
    return 0;
}

- (void)beginSheetModalForWindow:(NSWindow *)window
               completionHandler:(void (^)(long long))handler
{
    (void)window;
    if (handler != nil)
        handler(0);
}

@end
