// SPDX-License-Identifier: MIT
#import <AppKit/NSAlert.h>
#import <AppKit/NSButton.h>
#import <AppKit/NSTextField.h>
#import <AppKit/NSPanel.h>
#import <AppKit/NSView.h>
#import <AppKit/NSImageView.h>
#import <AppKit/NSApplication.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#include <stdarg.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <math.h>

static char PearsAlertAttributedMessageKey;
static char PearsAlertAttributedInformativeKey;
static char PearsAlertReturnCodeKey;
static char PearsAlertModalRunningKey;
static char PearsAlertHasCustomIconKey;

@interface NSImage (PearsAlertNamedImage)
+ (NSImage *)imageNamed:(NSString *)name;
@end

static NSImage *PearsAlertStyleImage(unsigned long long style)
{
    Class imageClass = NSClassFromString(@"NSImage");
    SEL imageNamedSelector = @selector(imageNamed:);
    if (imageClass == Nil || ![imageClass respondsToSelector:imageNamedSelector])
        return nil;
    NSImage *(*lookup)(id, SEL, NSString *) = (NSImage *(*)(id, SEL, NSString *))objc_msgSend;
    if (style == NSCriticalAlertStyle) {
        NSImage *badged = lookup(imageClass, imageNamedSelector, @"IconAlertCautionBadge");
        if (badged != nil)
            return badged;
        return lookup(imageClass, imageNamedSelector, @"NSCaution");
    }
    NSString *name = @"NSApplicationIcon";
    return lookup(imageClass, imageNamedSelector, name);
}

static void PearsAlertAssignIcon(NSImageView **imageViewStorage, NSImage *image)
{
    if (image == nil) {
        *imageViewStorage = nil;
        return;
    }
    if (*imageViewStorage == nil)
        *imageViewStorage = [[NSImageView alloc] initWithFrame:NSZeroRect];
    (*imageViewStorage).image = image;
    (*imageViewStorage).imageScaling = NSImageScaleProportionallyDown;
    (*imageViewStorage).imageAlignment = NSImageAlignTopLeft;
}

static double PearsAlertButtonWidth(NSString *title)
{
    double estimated = 28.0 + (double)title.length * 7.2;
    return fmax(72.0, fmin(220.0, estimated));
}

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
        PearsAlertAssignIcon(&_imageView, PearsAlertStyleImage(NSWarningAlertStyle));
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

- (NSImage *)icon
{
    return _imageView.image;
}

- (void)setIcon:(NSImage *)image
{
    objc_setAssociatedObject(self, &PearsAlertHasCustomIconKey, @(image != nil),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSImage *effectiveImage = image ?: PearsAlertStyleImage(_alertStyle);
    PearsAlertAssignIcon(&_imageView, effectiveImage);
    _layoutDone = 0;
}

- (NSArray *)buttons { return [_buttons copy]; }

- (NSButton *)addButtonWithTitle:(NSString *)title
{
    if (_buttons.count >= 3)
        return nil;
    NSButton *button = [[NSButton alloc] initWithFrame:NSMakeRect(0, 0, 0, 0)];
    if (button == nil)
        return nil;
    button.title = title ?: @"";
    button.target = self;
    button.action = @selector(alertButtonSelected:);
    button.tag = (long long)_buttons.count;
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
- (void)setAlertStyle:(unsigned long long)value
{
    _alertStyle = value;
    if (![objc_getAssociatedObject(self, &PearsAlertHasCustomIconKey) boolValue]) {
        PearsAlertAssignIcon(&_imageView, PearsAlertStyleImage(value));
    }
    _layoutDone = 0;
}
- (signed char)showsHelp { return _showsHelp; }
- (void)setShowsHelp:(signed char)value
{
    _showsHelp = value != 0;
    _layoutDone = 0;
}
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
    _layoutDone = 0;
}
- (NSButton *)suppressionButton { return _suppressionButton; }
- (NSWindow *)window
{
    if (!_layoutDone)
        [self layout];
    return (NSWindow *)_panel;
}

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
    if (_layoutDone)
        return;

    // TODO: Match Tahoe's narrow/wide constraint layouts, image, and help rows.

    NSString *message = self.messageText ?: @"";
    NSString *informative = self.informativeText ?: @"";
    double longestText = fmax((double)message.length, (double)informative.length);
    double contentWidth = fmax(260.0, fmin(520.0, 8.0 * longestText));
    double textInset = 24.0;
    double iconColumnWidth = _imageView == nil ? 0.0 : 64.0;
    double iconColumnGap = _imageView == nil ? 0.0 : 16.0;
    double textWidth = contentWidth - textInset * 2.0;
    double messageLines = fmax(1.0, ceil((double)message.length * 7.0 / textWidth));
    double informativeLines = informative.length == 0 ? 0.0 :
        fmax(1.0, ceil((double)informative.length * 7.0 / textWidth));
    double messageHeight = messageLines * 20.0;
    double informativeHeight = informativeLines * 18.0;
    double textBlockHeight = messageHeight + informativeHeight +
        (_messageField != nil && _informationField != nil ? _messagePadding : 0.0);
    double iconHeight = _imageView == nil ? 0.0 :
        fmin(64.0, fmax(0.0, _imageView.image.size.height));
    double contentRowHeight = fmax(textBlockHeight, iconHeight);
    double accessoryHeight = _accessoryView == nil ? 0.0 :
        fmax(0.0, _accessoryView.frame.size.height) + 12.0;
    double suppressionRowHeight = _showsSuppressionButton ? 40.0 : 0.0;
    double buttonWidths[3] = {0.0, 0.0, 0.0};
    NSUInteger buttonCount = MIN((NSUInteger)3, _buttons.count);
    double buttonRowWidth = 0.0;
    for (NSUInteger index = 0; index < buttonCount; index++) {
        buttonWidths[index] = PearsAlertButtonWidth(
            ((NSButton *)_buttons[index]).title ?: @"");
        buttonRowWidth += buttonWidths[index];
    }
    if (buttonCount > 1)
        buttonRowWidth += (double)(buttonCount - 1) * 10.0;
    double minimumWidth = _showsSuppressionButton ? 292.0 : 0.0;
    double panelWidth = fmax(minimumWidth,
        fmax(contentWidth + textInset * 2.0 + iconColumnWidth + iconColumnGap,
             buttonRowWidth + 48.0));
    double topInset = 22.0;
    double bottomInset = 20.0;
    double buttonHeight = 28.0;
    double panelHeight = topInset + contentRowHeight +
                         accessoryHeight + suppressionRowHeight + buttonHeight +
                         bottomInset + 16.0;
    _defaultPanelSize = (typeof(_defaultPanelSize)){panelWidth, panelHeight};
    _minButtonSize = (typeof(_minButtonSize)){72.0, buttonHeight};
    _buttonSpacing = 10.0;
    _buttonPadding = 24.0;
    _messagePadding = 10.0;
    _buttonSpacingMaxX = panelWidth - _buttonPadding;
    _buttonSpacingY = bottomInset;

    if (_panel == nil) {
        NSPanel *panel = [[NSPanel alloc]
            initWithContentRect:NSMakeRect(0.0, 0.0, panelWidth, panelHeight)
                      styleMask:NSWindowStyleMaskTitled
                        backing:2 defer:NO];
        _panel = (_NSAlertPanel *)panel;
    }
    NSPanel *panel = (NSPanel *)_panel;
    NSRect contentFrame = NSMakeRect(0.0, 0.0, panelWidth, panelHeight);
    NSView *content = [[NSView alloc] initWithFrame:contentFrame];
    double currentY = panelHeight - topInset;
    if (_messageField != nil) {
        currentY -= messageHeight;
        _messageField.frame = NSMakeRect(textInset + iconColumnWidth + iconColumnGap,
                                         currentY, textWidth, messageHeight);
        _messageField.maximumNumberOfLines = 0;
        [content addSubview:_messageField];
        currentY -= _messagePadding;
    }
    if (_informationField != nil) {
        currentY -= informativeHeight;
        _informationField.frame = NSMakeRect(textInset + iconColumnWidth + iconColumnGap,
                                             currentY, textWidth,
                                             informativeHeight);
        _informationField.maximumNumberOfLines = 0;
        [content addSubview:_informationField];
        currentY -= _messagePadding;
    }
    if (_imageView != nil) {
        double rowTop = panelHeight - topInset;
        double iconWidth = fmin(64.0, fmax(0.0, _imageView.image.size.width));
        _imageView.frame = NSMakeRect(textInset, rowTop - iconHeight,
                                      iconWidth, iconHeight);
        [content addSubview:_imageView];
    }
    if (_accessoryView != nil) {
        NSRect accessoryFrame = _accessoryView.frame;
        accessoryFrame.origin = NSMakePoint(textInset, currentY - accessoryFrame.size.height);
        _accessoryView.frame = accessoryFrame;
        [content addSubview:_accessoryView];
    }
    if (_showsSuppressionButton && _suppressionButton != nil) {
        _suppressionButton.frame = NSMakeRect(textInset,
                                               bottomInset + buttonHeight + 10.0,
                                               panelWidth * 0.55, buttonHeight);
        [content addSubview:_suppressionButton];
    }
    double buttonX = panelWidth - _buttonPadding;
    for (NSUInteger index = buttonCount; index > 0; index--) {
        NSButton *button = _buttons[index - 1];
        buttonX -= buttonWidths[index - 1];
        button.frame = NSMakeRect(buttonX, bottomInset, buttonWidths[index - 1],
                                  buttonHeight);
        [content addSubview:button];
        buttonX -= _buttonSpacing;
    }
    panel.contentView = content;
    _layoutDone = 1;
}

- (void)alertButtonSelected:(NSButton *)button
{
    if (button == nil || button.tag < 0 || button.tag >= 3 ||
        (NSUInteger)button.tag >= _buttons.count)
        return;
    long long response = NSAlertFirstButtonReturn + button.tag;
    objc_setAssociatedObject(self, &PearsAlertReturnCodeKey, @(response),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    void (^completion)(long long) = _completionHandler;
    _completionHandler = nil;
    if (_docWindow != nil && [_docWindow respondsToSelector:
        @selector(endSheet:returnCode:)]) {
        ((void (*)(id, SEL, id, long long))objc_msgSend)(
            _docWindow, @selector(endSheet:returnCode:), _panel, response);
    } else if ([objc_getAssociatedObject(self, &PearsAlertModalRunningKey) boolValue]) {
        NSApplication *application = [NSApplication sharedApplication];
        SEL stopModalSelector = @selector(stopModalWithCode:);
        if ([application respondsToSelector:stopModalSelector]) {
            ((void (*)(id, SEL, long long))objc_msgSend)(
                application, stopModalSelector, response);
        }
    }
    _docWindow = nil;
    if (completion != nil)
        completion(response);
}

- (long long)runModal
{
    NSNumber *response = objc_getAssociatedObject(self, &PearsAlertReturnCodeKey);
    if (response != nil)
        return response.longLongValue;
    [self layout];
    NSApplication *application = [NSApplication sharedApplication];
    SEL runModalSelector = @selector(runModalForWindow:);
    if ([application respondsToSelector:runModalSelector]) {
        objc_setAssociatedObject(self, &PearsAlertModalRunningKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        long long result = ((long long (*)(id, SEL, id))objc_msgSend)(
            application, runModalSelector, _panel);
        objc_setAssociatedObject(self, &PearsAlertModalRunningKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &PearsAlertReturnCodeKey, @(result),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return result;
    }
    // TODO: Provide NSApplication's modal event-loop bridge in this target.
    [(NSPanel *)_panel makeKeyAndOrderFront:nil];
    return 0;
}

- (void)beginSheetModalForWindow:(NSWindow *)window
               completionHandler:(void (^)(long long))handler
{
    [self layout];
    _docWindow = window;
    if (window != nil && [window respondsToSelector:
        @selector(beginSheet:completionHandler:)]) {
        void (^finished)(long long) = ^(long long response) {
            objc_setAssociatedObject(self, &PearsAlertReturnCodeKey, @(response),
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            self->_docWindow = nil;
            if (handler != nil)
                handler(response);
        };
        ((void (*)(id, SEL, id, id))objc_msgSend)(
            window, @selector(beginSheet:completionHandler:), _panel, finished);
    } else {
        // TODO: Attach this panel when NSWindow sheets enter the local ABI.
        _completionHandler = [handler copy];
        [(NSPanel *)_panel makeKeyAndOrderFront:nil];
    }
}

@end
