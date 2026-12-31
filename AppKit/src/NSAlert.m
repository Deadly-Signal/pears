// SPDX-License-Identifier: MIT
#import <AppKit/NSAlert.h>
#import <AppKit/NSButton.h>
#import <AppKit/NSTextField.h>
#import <AppKit/NSPanel.h>
#import <AppKit/NSView.h>
#import <AppKit/NSImageView.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSSecureTextField.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSInvocation.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSValue.h>
#import <CoreText/CTFont.h>
#import <CoreText/CTLine.h>
#import <CoreText/CTTypesetter.h>
#import <CoreText/CTStringAttributes.h>
#import <CoreGraphics/CGContext.h>
#import <CoreGraphics/CGBitmapContext.h>
#import <CoreGraphics/CGColorSpace.h>
#include <stdint.h>
#include <stdarg.h>
#include <stdlib.h>
#include <string.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <math.h>

static char PearsAlertAttributedMessageKey;
static char PearsAlertAttributedInformativeKey;
static char PearsAlertReturnCodeKey;
static char PearsAlertModalRunningKey;
static char PearsAlertHasCustomIconKey;
static char PearsAlertAccessoryOriginalFrameKey;
static char PearsAlertSuppressionValueKey;
static char PearsAlertPreviousKeyWindowKey;
static char PearsAlertSheetRunningKey;

enum { PearsAlertDefaultIconPixels = 64 };

/*
 * Persistence is opt-in: the delegate must expose a stable,
 * non-empty alertControllerIdentifier. The alert message is deliberately not
 * used as an identifier because unrelated alerts frequently share copy.
 */
static NSString *PearsAlertSuppressionDefaultsKey(NSAlert *alert)
{
    id delegate = alert.delegate;
    SEL identifierSelector = NSSelectorFromString(@"alertControllerIdentifier");
    if (delegate == nil || ![delegate respondsToSelector:identifierSelector])
        return nil;
    id (*getIdentifier)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
    id identifier = getIdentifier(delegate, identifierSelector);
    if (![identifier isKindOfClass:[NSString class]] ||
        [(NSString *)identifier length] == 0)
        return nil;
    return [@"NSAlertSuppression." stringByAppendingString:identifier];
}

static BOOL PearsAlertSavedSuppressionValue(NSAlert *alert)
{
    NSString *key = PearsAlertSuppressionDefaultsKey(alert);
    if (key == nil)
        return NO;
    Class defaultsClass = NSClassFromString(@"NSUserDefaults");
    SEL standardSelector = NSSelectorFromString(@"standardUserDefaults");
    SEL boolSelector = NSSelectorFromString(@"boolForKey:");
    if (defaultsClass == Nil || ![defaultsClass respondsToSelector:standardSelector])
        return NO;
    id (*standard)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
    id defaults = standard(defaultsClass, standardSelector);
    if (![defaults respondsToSelector:boolSelector])
        return NO;
    BOOL (*readValue)(id, SEL, id) = (BOOL (*)(id, SEL, id))objc_msgSend;
    return readValue(defaults, boolSelector, key);
}

static void PearsAlertStoreSuppressionValue(NSAlert *alert, BOOL value)
{
    NSString *key = PearsAlertSuppressionDefaultsKey(alert);
    if (key == nil)
        return;
    Class defaultsClass = NSClassFromString(@"NSUserDefaults");
    SEL standardSelector = NSSelectorFromString(@"standardUserDefaults");
    SEL setSelector = NSSelectorFromString(@"setBool:forKey:");
    if (defaultsClass == Nil || ![defaultsClass respondsToSelector:standardSelector])
        return;
    id (*standard)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
    id defaults = standard(defaultsClass, standardSelector);
    if ([defaults respondsToSelector:setSelector]) {
        void (*storeValue)(id, SEL, BOOL, id) =
            (void (*)(id, SEL, BOOL, id))objc_msgSend;
        storeValue(defaults, setSelector, value, key);
    }
}

static NSImage *PearsAlertComposeCriticalIcon(NSImage *applicationIcon,
                                               NSImage *cautionIcon);

static void PearsAlertRestoreKeyWindow(NSAlert *alert)
{
    NSWindow *previous = objc_getAssociatedObject(
        alert, &PearsAlertPreviousKeyWindowKey);
    objc_setAssociatedObject(alert, &PearsAlertPreviousKeyWindowKey, nil,
                              OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (previous == nil || ![previous respondsToSelector:@selector(makeKeyWindow)])
        return;
    ((void (*)(id, SEL))objc_msgSend)(previous, @selector(makeKeyWindow));
}

static void PearsAlertRememberKeyWindow(NSAlert *alert)
{
    NSApplication *application = [NSApplication sharedApplication];
    SEL keyWindowSelector = @selector(keyWindow);
    id previous = nil;
    if ([application respondsToSelector:keyWindowSelector])
        previous = ((id (*)(id, SEL))objc_msgSend)(application,
                                                   keyWindowSelector);
    objc_setAssociatedObject(alert, &PearsAlertPreviousKeyWindowKey, previous,
                              OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void PearsAlertNotifyDelegate(NSAlert *alert, long long response)
{
    id delegate = alert.delegate;
    SEL callback = NSSelectorFromString(
        @"alertDidEnd:returnCode:contextInfo:");
    if (delegate == nil || ![delegate respondsToSelector:callback])
        return;
    void (*notify)(id, SEL, id, long long, void *) =
        (void (*)(id, SEL, id, long long, void *))objc_msgSend;
    notify(delegate, callback, alert, response, NULL);
}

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
        NSImage *applicationIcon = lookup(imageClass, imageNamedSelector,
                                            @"NSApplicationIcon");
        NSImage *cautionIcon = lookup(imageClass, imageNamedSelector, @"NSCaution");
        NSImage *composed = PearsAlertComposeCriticalIcon(applicationIcon,
                                                           cautionIcon);
        return composed ?: cautionIcon;
    }
    NSString *name = @"NSApplicationIcon";
    return lookup(imageClass, imageNamedSelector, name);
}

static NSImageView *PearsAlertAssignIcon(NSImageView *imageView, NSImage *image)
{
    if (image == nil) {
        return nil;
    }
    if (imageView == nil)
        imageView = [[NSImageView alloc] initWithFrame:NSZeroRect];
    imageView.image = image;
    imageView.imageScaling = NSImageScaleProportionallyDown;
    imageView.imageAlignment = NSImageAlignTopLeft;
    return imageView;
}

static NSImage *PearsAlertComposeCriticalIcon(NSImage *applicationIcon,
                                               NSImage *cautionIcon)
{
    if (applicationIcon == nil || cautionIcon == nil)
        return nil;

    const size_t dimension = PearsAlertDefaultIconPixels;
    const size_t bytesPerRow = dimension * 4;
    uint8_t *pixels = calloc(dimension * dimension, 4);
    if (pixels == NULL)
        return nil;

    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    if (colorSpace == NULL) {
        free(pixels);
        return nil;
    }
    CGContextRef context = CGBitmapContextCreate(pixels, dimension, dimension,
        8, bytesPerRow, colorSpace,
        kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(colorSpace);
    if (context == NULL) {
        free(pixels);
        return nil;
    }

    NSGraphicsContext *previous = [NSGraphicsContext currentContext];
    NSGraphicsContext *current = [[NSGraphicsContext alloc]
        initWithCGContext:context];
    if (current == nil) {
        CGContextRelease(context);
        free(pixels);
        return nil;
    }
    NSImage *composed = nil;
    @try {
        [NSGraphicsContext setCurrentContext:current];
        if ([NSGraphicsContext currentContext] == current) {
            [applicationIcon drawInRect:NSMakeRect(0.0, 0.0, dimension, dimension)
                               fromRect:NSZeroRect operation:NSCompositeCopy
                               fraction:1.0];
            double badgeBox = (double)dimension * 0.42;
            NSSize cautionSize = cautionIcon.size;
            if (!isfinite(cautionSize.width) || cautionSize.width <= 0.0 ||
                !isfinite(cautionSize.height) || cautionSize.height <= 0.0)
                cautionSize = NSMakeSize(badgeBox, badgeBox);
            double badgeScale = fmin(badgeBox / cautionSize.width,
                                     badgeBox / cautionSize.height);
            double badgeWidth = cautionSize.width * badgeScale;
            double badgeHeight = cautionSize.height * badgeScale;
            [cautionIcon drawInRect:NSMakeRect((double)dimension - badgeWidth,
                0.0, badgeWidth, badgeHeight) fromRect:NSZeroRect
                operation:NSCompositeSourceOver fraction:1.0];
            CGImageRef image = CGBitmapContextCreateImage(context);
            if (image != NULL) {
                composed = [[NSImage alloc] initWithCGImage:image
                    size:NSMakeSize(dimension, dimension)];
                CGImageRelease(image);
            }
        }
    } @finally {
        [NSGraphicsContext setCurrentContext:previous];
        CGContextRelease(context);
        free(pixels);
    }
    return composed;
}

typedef struct {
    double naturalWidth;
    double height;
} PearsAlertTextMetrics;

static PearsAlertTextMetrics PearsAlertMeasureText(NSAttributedString *source,
                                                    double availableWidth,
                                                    double fontSize)
{
    PearsAlertTextMetrics metrics = {0.0, 0.0};
    if (source.length == 0 || !isfinite(availableWidth) || availableWidth <= 0.0)
        return metrics;

    NSAttributedString *attributed = source;
    NSRange fontEffectiveRange = NSMakeRange(0, 0);
    if ([source attribute:(__bridge id)kCTFontAttributeName
                   atIndex:0
            effectiveRange:&fontEffectiveRange] == nil) {
        CTFontRef font = CTFontCreateUIFontForLanguage(kCTFontUIFontSystem,
                                                        fontSize, NULL);
        if (font == NULL)
            return metrics;
        NSMutableAttributedString *withDefaultFont = [source mutableCopy];
        [withDefaultFont addAttribute:(__bridge id)kCTFontAttributeName
                                value:(__bridge id)font
                                range:NSMakeRange(0, source.length)];
        attributed = withDefaultFont;
        CFRelease(font);
    }
    CTTypesetterRef typesetter = CTTypesetterCreateWithAttributedString(
        (__bridge CFAttributedStringRef)attributed);
    if (typesetter == NULL)
        return metrics;

    CFIndex textLength = (CFIndex)attributed.length;
    CFIndex textIndex = 0;
    while (textIndex < textLength) {
        CFIndex lineLength = CTTypesetterSuggestLineBreak(typesetter, textIndex,
                                                           availableWidth);
        if (lineLength <= 0)
            lineLength = 1;
        CTLineRef line = CTTypesetterCreateLine(typesetter,
            CFRangeMake(textIndex, lineLength));
        if (line == NULL)
            break;
        CFRange range = CTLineGetStringRange(line);
        double ascent = 0.0, descent = 0.0, leading = 0.0;
        double width = CTLineGetTypographicBounds(line, &ascent, &descent,
                                                   &leading);
        if (isfinite(width) && width > metrics.naturalWidth)
            metrics.naturalWidth = width;
        double lineHeight = ascent + descent + leading;
        if (isfinite(lineHeight) && lineHeight > 0.0)
            metrics.height += lineHeight;
        CFRelease(line);
        if (range.length <= 0)
            break;
        textIndex = range.location + range.length;
    }
    CFRelease(typesetter);
    return metrics;
}

static double PearsAlertButtonWidth(NSString *title)
{
    NSAttributedString *attributedTitle =
        [[NSAttributedString alloc] initWithString:title ?: @""];
    PearsAlertTextMetrics metrics = PearsAlertMeasureText(attributedTitle, 1000000.0,
                                                          13.0);
    // Tahoe's legacy button placement receives measured widths from the
    // button cells. Keep measured text plus horizontal bezel allowance,
    // bounded by the standard alert button minimum and a usable maximum.
    double measured = metrics.naturalWidth + 32.0;
    if (!isfinite(measured))
        measured = 72.0;
    return fmax(72.0, fmin(220.0, measured));
}

static BOOL PearsAlertTitleIsCancelAction(NSString *title)
{
    if (title.length == 0)
        return NO;
    /*
     * NSAlert has no public button-role property. Resolve the conventional
     * action labels through AppKit's bundle first, so the key equivalent
     * follows the user's interface language instead of English-only strings.
     * The English fallbacks keep this usable in minimal hosts without bundle
     * localization resources.
     */
    Class bundleClass = NSClassFromString(@"NSBundle");
    id bundle = nil;
    SEL bundleSelector = NSSelectorFromString(@"bundleForClass:");
    if (bundleClass != Nil && [bundleClass respondsToSelector:bundleSelector]) {
        id (*getBundle)(id, SEL, Class) = (id (*)(id, SEL, Class))objc_msgSend;
        bundle = getBundle(bundleClass, bundleSelector, [NSAlert class]);
    }
    SEL localizedSelector = NSSelectorFromString(
        @"localizedStringForKey:value:table:");
    NSString *labels[] = {@"Cancel", @"Close", @"Don't Save",
                          @"Do Not Save", @"Discard"};
    for (NSUInteger index = 0; index < sizeof(labels) / sizeof(labels[0]); index++) {
        NSString *label = labels[index];
        if ([bundle respondsToSelector:localizedSelector]) {
            NSString *(*localized)(id, SEL, id, id, id) =
                (NSString *(*)(id, SEL, id, id, id))objc_msgSend;
            NSString *candidate = localized(bundle, localizedSelector, label,
                                               label, @"NSAlert");
            if (candidate.length > 0 &&
                [title localizedCaseInsensitiveCompare:candidate] == NSOrderedSame)
                return YES;
        }
        if ([title localizedCaseInsensitiveCompare:label] == NSOrderedSame)
            return YES;
    }
    return NO;
}

@implementation NSAlert

- (void)cancelOperation:(id)sender
{
    (void)sender;
    // Escape and the standard cancel command use the same terminal path as a
    // window close. NSAlert has no public cancel-button identity to infer.
    objc_setAssociatedObject(self, &PearsAlertReturnCodeKey,
                             @(NSRunAbortedResponse),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    void (^completion)(long long) = _completionHandler;
    _completionHandler = nil;
    NSWindow *docWindow = _docWindow;
    _docWindow = nil;
    objc_setAssociatedObject(self, &PearsAlertSheetRunningKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (docWindow != nil && [docWindow respondsToSelector:
        @selector(endSheet:returnCode:)]) {
        ((void (*)(id, SEL, id, long long))objc_msgSend)(
            docWindow, @selector(endSheet:returnCode:), _panel,
            NSRunAbortedResponse);
    } else if ([objc_getAssociatedObject(self, &PearsAlertModalRunningKey)
                boolValue]) {
        NSApplication *application = [NSApplication sharedApplication];
        SEL stopModalSelector = @selector(stopModalWithCode:);
        if ([application respondsToSelector:stopModalSelector])
            ((void (*)(id, SEL, long long))objc_msgSend)(
                application, stopModalSelector, NSRunAbortedResponse);
    } else {
        PearsAlertNotifyDelegate(self, NSRunAbortedResponse);
    }
    PearsAlertRestoreKeyWindow(self);
    if (completion != nil)
        completion(NSRunAbortedResponse);
}

- (BOOL)windowShouldClose:(NSWindow *)window
{
    if (window != (NSWindow *)_panel)
        return YES;
    [self cancelOperation:nil];
    return NO;
}

+ (instancetype)alertWithError:(id)error
{
    NSAlert *alert = [[self alloc] init];
    if (error == nil) {
        alert.messageText = @"An unknown error occurred.";
        return alert;
    }
    SEL descriptionSelector = @selector(localizedDescription);
    if ([error respondsToSelector:descriptionSelector]) {
        NSString *(*getDescription)(id, SEL) =
            (NSString *(*)(id, SEL))objc_msgSend;
        id description = getDescription(error, descriptionSelector);
        if ([description isKindOfClass:[NSString class]])
            alert.messageText = description;
    }
    SEL failureSelector = @selector(localizedFailureReason);
    if ([error respondsToSelector:failureSelector]) {
        NSString *(*getFailureReason)(id, SEL) =
            (NSString *(*)(id, SEL))objc_msgSend;
        id reason = getFailureReason(error, failureSelector);
        if ([reason isKindOfClass:[NSString class]] && [reason length] > 0)
            alert.informativeText = reason;
    }
    SEL suggestionSelector = @selector(localizedRecoverySuggestion);
    if ([error respondsToSelector:suggestionSelector]) {
        NSString *(*getSuggestion)(id, SEL) =
            (NSString *(*)(id, SEL))objc_msgSend;
        id suggestion = getSuggestion(error, suggestionSelector);
        if ([suggestion isKindOfClass:[NSString class]] &&
            [suggestion length] > 0) {
            NSString *existing = alert.informativeText;
            alert.informativeText = existing.length > 0 ?
                [NSString stringWithFormat:@"%@\n%@", existing, suggestion] :
                suggestion;
        }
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
        _imageView = PearsAlertAssignIcon(_imageView,
            PearsAlertStyleImage(NSWarningAlertStyle));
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
    if ([_messageField respondsToSelector:@selector(setAccessibilityLabel:)])
        ((void (*)(id, SEL, id))objc_msgSend)(_messageField,
            @selector(setAccessibilityLabel:), @"Alert");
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
    if ([_informationField respondsToSelector:@selector(setAccessibilityLabel:)])
        ((void (*)(id, SEL, id))objc_msgSend)(_informationField,
            @selector(setAccessibilityLabel:), @"Alert details");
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
    BOOL hadCustomIcon =
        [objc_getAssociatedObject(self, &PearsAlertHasCustomIconKey) boolValue];
    BOOL hasCustomIcon = image != nil;
    NSImage *effectiveImage = image ?: PearsAlertStyleImage(_alertStyle);
    if (hadCustomIcon == hasCustomIcon && _imageView.image == effectiveImage)
        return;

    objc_setAssociatedObject(self, &PearsAlertHasCustomIconKey, @(image != nil),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _imageView = PearsAlertAssignIcon(_imageView, effectiveImage);
    _layoutDone = 0;
}

- (NSArray *)buttons { return [_buttons copy]; }

- (NSTextField *)addTextFieldWithTitle:(NSString *)title
{
    NSTextField *field = [[NSTextField alloc] initWithFrame:NSZeroRect];
    if (field == nil)
        return nil;
    // TODO: Tahoe accepts the title string here, but the class dump does not
    // establish whether it is a placeholder or a label in every appearance.
    if ([field respondsToSelector:@selector(setPlaceholderString:)])
        field.placeholderString = title ?: @"";
    [self _addTextField:field];
    return field;
}

- (NSTextField *)addSecureTextFieldWithTitle:(NSString *)title
{
    NSTextField *field = [[NSSecureTextField alloc] initWithFrame:NSZeroRect];
    if (field == nil)
        return nil;
    // TODO: Keep the title-to-placeholder mapping under runtime verification.
    if ([field respondsToSelector:@selector(setPlaceholderString:)])
        field.placeholderString = title ?: @"";
    [self _addTextField:field];
    return field;
}

- (void)_addTextField:(NSTextField *)field
{
    if (field == nil || [_textFields containsObject:field])
        return;
    [_textFields addObject:field];
    _layoutDone = 0;
}

- (NSArray *)textFields
{
    return [_textFields copy] ?: @[];
}

- (NSButton *)addButtonWithTitle:(NSString *)title
{
    // Tahoe reuses the preallocated first/second/third button slots and
    // returns nil only after all three have been occupied.
    NSButton *existing = _buttons.count == 0 ? _first :
        (_buttons.count == 1 ? _second :
         (_buttons.count == 2 ? _third : nil));
    if (existing != nil) {
        existing.title = title ?: @"";
        _layoutDone = 0;
        return existing;
    }
    if (_buttons.count >= 3)
        return nil;
    NSButton *button = [[NSButton alloc] initWithFrame:NSMakeRect(0, 0, 0, 0)];
    if (button == nil)
        return nil;
    button.title = title ?: @"";
    if ([button respondsToSelector:@selector(setAccessibilityLabel:)])
        ((void (*)(id, SEL, id))objc_msgSend)(button,
            @selector(setAccessibilityLabel:), button.title);
    button.target = self;
    button.action = @selector(alertButtonSelected:);
    button.tag = (long long)(NSAlertFirstButtonReturn + _buttons.count);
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
- (void)_setPresentationStyle:(unsigned long long)style
{
    // Keep controller presentation separate from the warning/critical style.
    if (_presentationStyle != style) {
        _presentationStyle = style;
        _layoutDone = 0;
    }
}
- (void)setAlertStyle:(unsigned long long)value
{
    // Keep the public enum stable; unknown values use warning presentation.
    _alertStyle = value <= NSCriticalAlertStyle ? value : NSWarningAlertStyle;
    if (![objc_getAssociatedObject(self, &PearsAlertHasCustomIconKey) boolValue]) {
        _imageView = PearsAlertAssignIcon(_imageView,
                                          PearsAlertStyleImage(_alertStyle));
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
- (void)setHelpAnchor:(NSString *)value
{
    _helpAnchor = [value copy];
    _layoutDone = 0;
}
- (id)delegate { return _delegate; }
- (void)setDelegate:(id)value
{
    _delegate = value;
    // An explicitly toggled value belongs to this alert instance. Otherwise
    // changing its owner should reload that owner's persisted preference.
    if (_suppressionButton != nil &&
        objc_getAssociatedObject(self, &PearsAlertSuppressionValueKey) == nil)
        _suppressionButton.state = PearsAlertSavedSuppressionValue(self);
}
- (NSView *)accessoryView { return _accessoryView; }
- (void)setAccessoryView:(NSView *)value
{
    // Tahoe leaves the existing constraint layout intact when the accessory
    // identity is unchanged. Besides avoiding needless layout work, this
    // preserves any caller-adjusted frame on the currently installed view.
    if (_accessoryView == value)
        return;
    if (value != nil) {
        NSRect frame = value.frame;
        objc_setAssociatedObject(value, &PearsAlertAccessoryOriginalFrameKey,
            [NSValue valueWithRect:frame], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    _accessoryView = value;
    _layoutDone = 0;
}
- (signed char)showsSuppressionButton { return _showsSuppressionButton; }
- (void)setShowsSuppressionButton:(signed char)value
{
    // Tahoe stores the signed-char property value verbatim. Keep the button
    // instance when hidden: callers may hold it, and its checked state belongs
    // to the alert rather than to a particular presentation of the row.
    _showsSuppressionButton = value;
    if (_showsSuppressionButton && _suppressionButton == nil) {
        _suppressionButton = [[NSButton alloc] initWithFrame:NSZeroRect];
        _suppressionButton.title = @"Do not show this message again";
        if ([_suppressionButton respondsToSelector:
                @selector(setAccessibilityLabel:)])
            ((void (*)(id, SEL, id))objc_msgSend)(_suppressionButton,
                @selector(setAccessibilityLabel:), _suppressionButton.title);
        _suppressionButton.bezelStyle = NSBezelStyleSmallSquare;
        _suppressionButton.state =
            (objc_getAssociatedObject(self, &PearsAlertSuppressionValueKey) != nil ?
             [objc_getAssociatedObject(self, &PearsAlertSuppressionValueKey)
                boolValue] : PearsAlertSavedSuppressionValue(self));
        _suppressionButton.target = self;
        _suppressionButton.action = @selector(alertButtonSelected:);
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
    if (value != nil)
        _messageField.attributedStringValue = value;
    else
        _messageField.stringValue = @"";
    // Keep the plain-text getter synchronized with the attributed source while
    // retaining the attributed value for callers that ask for it explicitly.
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
    if (value != nil)
        _informationField.attributedStringValue = value;
    else
        _informationField.stringValue = @"";
    // Keep the plain-text getter synchronized with the attributed source while
    // retaining the attributed value for callers that ask for it explicitly.
    _layoutDone = 0;
}

- (void)layout
{
    if (_layoutDone)
        return;

    // Accessory views participate in alert layout but keep their caller-sized
    // dimensions. Reject unusable geometry before it can poison panel sizing.

    NSString *message = self.messageText ?: @"";
    NSString *informative = self.informativeText ?: @"";
    if (_showsHelp && _helpButton == nil) {
        _helpButton = [[NSButton alloc] initWithFrame:NSZeroRect];
        _helpButton.title = @"";
        _helpButton.bezelStyle = NSHelpButtonBezelStyle;
        _helpButton.tag = NSAlertHelpButtonTag;
        if ([_helpButton respondsToSelector:@selector(setAccessibilityLabel:)])
            ((void (*)(id, SEL, id))objc_msgSend)(_helpButton,
                @selector(setAccessibilityLabel:), @"Help");
        _helpButton.target = self;
        _helpButton.action = @selector(alertButtonSelected:);
    }
    NSAttributedString *messageSource = self.attributedMessageText ?:
        [[NSAttributedString alloc] initWithString:message];
    NSAttributedString *informativeSource = self.attributedInformativeText ?:
        [[NSAttributedString alloc] initWithString:informative];
    PearsAlertTextMetrics naturalMessage = PearsAlertMeasureText(messageSource,
                                                                  1000000.0, 13.0);
    PearsAlertTextMetrics naturalInformative = PearsAlertMeasureText(informativeSource,
                                                                       1000000.0, 12.0);
    double naturalTextWidth = fmax(naturalMessage.naturalWidth,
                                   naturalInformative.naturalWidth);
    // Tahoe selects different constraint appearances by alert style. Preserve
    // the shared measured-text baseline while giving informational alerts a
    // compact column and critical alerts extra room for their more prominent
    // presentation.
    double minimumTextWidth = _alertStyle == NSInformationalAlertStyle ?
        196.0 : 212.0;
    double maximumTextWidth = _alertStyle == NSCriticalAlertStyle ?
        520.0 : 472.0;
    // Tahoe's long-form warning/critical dialogs favor a wider column, while
    // informational alerts remain compact. Unknown enum values use warning
    // geometry rather than accidentally selecting the critical presentation.
    double textWidth = fmax(minimumTextWidth,
                            fmin(maximumTextWidth, naturalTextWidth));
    PearsAlertTextMetrics messageMetrics = PearsAlertMeasureText(messageSource,
                                                                  textWidth, 13.0);
    PearsAlertTextMetrics informativeMetrics = PearsAlertMeasureText(informativeSource,
                                                                      textWidth, 12.0);
    double contentWidth = textWidth + 48.0;
    double textInset = 24.0;
    double iconColumnWidth = _imageView == nil ? 0.0 : 64.0;
    double iconColumnGap = _imageView == nil ? 0.0 : 16.0;
    double messageHeight = messageMetrics.height;
    double informativeHeight = informativeMetrics.height;
    double textBlockHeight = messageHeight + informativeHeight +
        (message.length > 0 && informative.length > 0 ? _messagePadding : 0.0);
    double iconHeight = _imageView == nil ? 0.0 :
        fmin(64.0, fmax(0.0, _imageView.image.size.height));
    double contentRowHeight = fmax(textBlockHeight, iconHeight);
    NSValue *savedAccessoryFrame = _accessoryView == nil ? nil :
        objc_getAssociatedObject(_accessoryView, &PearsAlertAccessoryOriginalFrameKey);
    NSRect accessoryBounds = savedAccessoryFrame != nil ?
        savedAccessoryFrame.rectValue : (_accessoryView == nil ? NSZeroRect :
                                        _accessoryView.frame);
    double accessoryWidth = isfinite(accessoryBounds.size.width) ?
        fmax(0.0, accessoryBounds.size.width) : 0.0;
    double accessoryContentHeight = isfinite(accessoryBounds.size.height) ?
        fmax(0.0, accessoryBounds.size.height) : 0.0;
    double accessoryGap = _accessoryView == nil ? 0.0 : 12.0;
    double accessoryHeight = _accessoryView == nil ? 0.0 :
        accessoryContentHeight + accessoryGap;
    double suppressionRowHeight = _showsSuppressionButton ? 38.0 : 0.0;
    double textFieldsHeight = _textFields.count == 0 ? 0.0 :
        (double)_textFields.count * 28.0 +
        (double)(_textFields.count - 1) * 6.0 + 8.0;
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
        fmax(fmax(contentWidth + textInset * 2.0 + iconColumnWidth +
                  iconColumnGap, accessoryWidth + textInset * 2.0),
             buttonRowWidth + 48.0));
    double topInset = 22.0;
    double bottomInset = 20.0;
    double buttonHeight = 28.0;
    double helpRowHeight = _showsHelp ? 28.0 : 0.0;
    double panelHeight = topInset + contentRowHeight +
                         accessoryHeight + textFieldsHeight +
                         suppressionRowHeight + helpRowHeight +
                         buttonHeight + bottomInset + 16.0;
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
        // NSWindow delegates window-close requests before dismissing a panel.
        // The alert remains the response owner so close and Escape cannot
        // bypass sheet/modal completion.
        if ([panel respondsToSelector:@selector(setDelegate:)])
            ((void (*)(id, SEL, id))objc_msgSend)(
                panel, @selector(setDelegate:), self);
        _panel = (_NSAlertPanel *)panel;
    }
    NSPanel *panel = (NSPanel *)_panel;
    NSRect panelFrame = panel.frame;
    NSRect desiredPanelFrame = [NSPanel frameRectForContentRect:
        NSMakeRect(panelFrame.origin.x, panelFrame.origin.y, panelWidth,
                   panelHeight) styleMask:NSWindowStyleMaskTitled];
    if (panelFrame.size.width != desiredPanelFrame.size.width ||
        panelFrame.size.height != desiredPanelFrame.size.height) {
        // Keep the alert's top edge stable while content changes its measured
        // size, matching the constraint layout's top-anchored presentation.
        panelFrame.origin.y += panelFrame.size.height -
            desiredPanelFrame.size.height;
        panelFrame.size = desiredPanelFrame.size;
        [panel setFrame:panelFrame display:NO];
    }
    NSRect contentFrame = NSMakeRect(0.0, 0.0, panelWidth, panelHeight);
    NSView *content = [[NSView alloc] initWithFrame:contentFrame];
    double currentY = panelHeight - topInset;
    if (_messageField != nil) {
        currentY -= messageHeight;
        _messageField.frame = NSMakeRect(textInset + iconColumnWidth + iconColumnGap,
                                         currentY, textWidth, messageHeight);
        _messageField.maximumNumberOfLines = 0;
        [content addSubview:_messageField];
        if (_messageField.stringValue.length > 0 &&
            _informationField.stringValue.length > 0)
            currentY -= _messagePadding;
    }
    if (_informationField != nil) {
        currentY -= informativeHeight;
        _informationField.frame = NSMakeRect(textInset + iconColumnWidth + iconColumnGap,
                                             currentY, textWidth,
                                             informativeHeight);
        _informationField.maximumNumberOfLines = 0;
        [content addSubview:_informationField];
    }
    if (_messageField == nil && _informationField == nil)
        currentY = panelHeight - topInset - contentRowHeight;
    if (_imageView != nil) {
        double rowTop = panelHeight - topInset;
        double iconWidth = fmin(64.0, fmax(0.0, _imageView.image.size.width));
        _imageView.frame = NSMakeRect(textInset, rowTop - iconHeight,
                                      iconWidth, iconHeight);
        if ([_imageView respondsToSelector:@selector(setAccessibilityLabel:)]) {
            NSString *label = message.length > 0 ? message :
                (informative.length > 0 ? informative : @"Alert icon");
            ((void (*)(id, SEL, id))objc_msgSend)(_imageView,
                @selector(setAccessibilityLabel:), label);
        }
        [content addSubview:_imageView];
    }
    if (_accessoryView != nil) {
        NSRect accessoryFrame = accessoryBounds;
        accessoryFrame.origin = NSMakePoint((panelWidth - accessoryWidth) * 0.5,
            currentY - textFieldsHeight - accessoryContentHeight - accessoryGap);
        _accessoryView.frame = accessoryFrame;
        [content addSubview:_accessoryView];
    }
    for (NSTextField *field in _textFields) {
        currentY -= 28.0;
        field.frame = NSMakeRect(textInset, currentY, panelWidth - 2.0 * textInset,
                                 24.0);
        [content addSubview:field];
        currentY -= 6.0;
    }
    if (_showsSuppressionButton && _suppressionButton != nil) {
        _suppressionButton.frame = NSMakeRect(textInset,
            bottomInset + buttonHeight + (suppressionRowHeight - 22.0) * 0.5,
            fmax(0.0, panelWidth - 2.0 * textInset), 22.0);
        [content addSubview:_suppressionButton];
    }
    if (_showsHelp && _helpButton != nil) {
        _helpButton.frame = NSMakeRect(textInset, bottomInset + buttonHeight +
            suppressionRowHeight, 24.0, 24.0);
        [content addSubview:_helpButton];
    }
    double buttonX = panelWidth - _buttonPadding;
    for (NSUInteger index = buttonCount; index > 0; index--) {
        NSButton *button = _buttons[index - 1];
        buttonX -= buttonWidths[index - 1];
        button.frame = NSMakeRect(buttonX, bottomInset, buttonWidths[index - 1],
                                  buttonHeight);
        // The first alert action is Tahoe's default action and is activated by
        // Return. Clear it on every layout so caller edits cannot leave a stale
        // default on a different slot.
        button.keyEquivalent = index == 1 ? @"\r" :
            (PearsAlertTitleIsCancelAction(button.title) ? @"\e" : @"");
        [content addSubview:button];
        buttonX -= _buttonSpacing;
    }
    panel.contentView = content;
    _layoutDone = 1;
}

- (void)alertButtonSelected:(NSButton *)button
{
    if (button == _helpButton && button.tag == NSAlertHelpButtonTag &&
        _showsHelp) {
        id delegate = self.delegate;
        SEL callback = @selector(alertShowHelp:);
        if ([delegate respondsToSelector:callback]) {
            signed char (*invoke)(id, SEL, id) =
                (signed char (*)(id, SEL, id))objc_msgSend;
            (void)invoke(delegate, callback, self);
        }
        return;
    }
    if (button == _suppressionButton && _showsSuppressionButton) {
        button.state = button.state == 0 ? 1 : 0;
        objc_setAssociatedObject(self, &PearsAlertSuppressionValueKey,
                                 @(button.state != 0),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        PearsAlertStoreSuppressionValue(self, button.state != 0);
        return;
    }
    if (button == nil)
        return;
    NSUInteger buttonIndex = [_buttons indexOfObjectIdenticalTo:button];
    if (buttonIndex == NSNotFound || buttonIndex >= 3)
        return;
    // A client can customize a button's tag. Resolve the public return code
    // from its stable slot instead, so tags cannot redirect or disable actions.
    long long response = NSAlertFirstButtonReturn + (long long)buttonIndex;
    objc_setAssociatedObject(self, &PearsAlertReturnCodeKey, @(response),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    void (^completion)(long long) = _completionHandler;
    _completionHandler = nil;
    NSWindow *docWindow = _docWindow;
    _docWindow = nil;
    objc_setAssociatedObject(self, &PearsAlertSheetRunningKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (docWindow != nil && [docWindow respondsToSelector:
        @selector(endSheet:returnCode:)]) {
        ((void (*)(id, SEL, id, long long))objc_msgSend)(
            docWindow, @selector(endSheet:returnCode:), _panel, response);
    } else if ([objc_getAssociatedObject(self, &PearsAlertModalRunningKey) boolValue]) {
        NSApplication *application = [NSApplication sharedApplication];
        SEL stopModalSelector = @selector(stopModalWithCode:);
        if ([application respondsToSelector:stopModalSelector]) {
            ((void (*)(id, SEL, long long))objc_msgSend)(
                application, stopModalSelector, response);
        }
    } else {
        PearsAlertNotifyDelegate(self, response);
    }
    PearsAlertRestoreKeyWindow(self);
    if (completion != nil)
        completion(response);
}

- (long long)runModal
{
    [self layout];
    if (_panel == nil)
        return NSRunAbortedResponse;
    NSApplication *application = [NSApplication sharedApplication];
    objc_setAssociatedObject(self, &PearsAlertReturnCodeKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    SEL beginSelector = @selector(beginModalSessionForWindow:);
    SEL runSelector = @selector(runModalSession:);
    SEL endSelector = @selector(endModalSession:);
    if ([application respondsToSelector:beginSelector] &&
        [application respondsToSelector:runSelector] &&
        [application respondsToSelector:endSelector] &&
        ![objc_getAssociatedObject(self, &PearsAlertModalRunningKey) boolValue]) {
        PearsAlertRememberKeyWindow(self);
        objc_setAssociatedObject(self, &PearsAlertModalRunningKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        NSModalSession session = NULL;
        long long result = NSRunAbortedResponse;
        @try {
            NSModalSession (*begin)(id, SEL, id) =
                (NSModalSession (*)(id, SEL, id))objc_msgSend;
            session = begin(application, beginSelector, _panel);
            if (session != NULL) {
                NSInteger response;
                do {
                    NSInteger (*run)(id, SEL, NSModalSession) =
                        (NSInteger (*)(id, SEL, NSModalSession))objc_msgSend;
                    response = run(application, runSelector, session);
                } while (response == NSRunContinuesResponse);
                result = response;
            }
        } @finally {
            if (session != NULL) {
                void (*end)(id, SEL, NSModalSession) =
                    (void (*)(id, SEL, NSModalSession))objc_msgSend;
                end(application, endSelector, session);
            }
            objc_setAssociatedObject(self, &PearsAlertModalRunningKey, nil,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        PearsAlertRestoreKeyWindow(self);
        objc_setAssociatedObject(self, &PearsAlertReturnCodeKey, @(result),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        /*
         * Button actions stop the modal session but defer delegate delivery
         * until runModal has unwound. This keeps the callback on the caller's
         * run-loop path and prevents the callback from racing endModalSession.
         */
        PearsAlertNotifyDelegate(self, result);
        return result;
    }
    // A host without modal-session support cannot safely block waiting for UI.
    PearsAlertRememberKeyWindow(self);
    [(NSPanel *)_panel makeKeyAndOrderFront:nil];
    return NSRunAbortedResponse;
}

- (void)beginSheetModalForWindow:(NSWindow *)window
               completionHandler:(void (^)(long long))handler
{
    if ([objc_getAssociatedObject(self, &PearsAlertSheetRunningKey) boolValue]) {
        if (handler != nil)
            handler(NSRunAbortedResponse);
        return;
    }
    [self layout];
    if (_panel == nil) {
        if (handler != nil)
            handler(NSRunAbortedResponse);
        return;
    }
    // Each presentation has independent completion and response state. In
    // particular, reusing an alert after a prior button press must still
    // attach a new sheet rather than exposing the old response.
    _completionHandler = nil;
    objc_setAssociatedObject(self, &PearsAlertReturnCodeKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _docWindow = window;
    objc_setAssociatedObject(self, &PearsAlertSheetRunningKey, @YES,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    PearsAlertRememberKeyWindow(self);
    if (window != nil && [window respondsToSelector:
        @selector(beginSheet:completionHandler:)]) {
        void (^finished)(long long) = ^(long long response) {
            objc_setAssociatedObject(self, &PearsAlertReturnCodeKey, @(response),
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            self->_docWindow = nil;
            objc_setAssociatedObject(self, &PearsAlertSheetRunningKey, nil,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            PearsAlertRestoreKeyWindow(self);
            PearsAlertNotifyDelegate(self, response);
            if (handler != nil)
                handler(response);
        };
        ((void (*)(id, SEL, id, id))objc_msgSend)(
            window, @selector(beginSheet:completionHandler:), _panel, finished);
    } else {
        // A window-less presentation has no sheet lifecycle. Retain the
        // completion until an alert button is pressed and show the panel.
        _completionHandler = [handler copy];
        [(NSPanel *)_panel makeKeyAndOrderFront:nil];
    }
}

- (void)beginSheetModalForWindow:(NSWindow *)window
                   modalDelegate:(id)delegate
                  didEndSelector:(SEL)selector
                     contextInfo:(void *)contextInfo
{
    [self beginSheetModalForWindow:window completionHandler:^(long long response) {
        if (delegate == nil || selector == NULL ||
            ![delegate respondsToSelector:selector])
            return;
        NSMethodSignature *signature = [delegate methodSignatureForSelector:selector];
        if (signature == nil || signature.numberOfArguments != 5 ||
            strcmp(signature.methodReturnType, @encode(void)) != 0 ||
            strcmp([signature getArgumentTypeAtIndex:2], @encode(id)) != 0 ||
            strcmp([signature getArgumentTypeAtIndex:3], @encode(long long)) != 0 ||
            strcmp([signature getArgumentTypeAtIndex:4], @encode(void *)) != 0)
            return;
        NSInvocation *invocation =
            [NSInvocation invocationWithMethodSignature:signature];
        invocation.target = delegate;
        invocation.selector = selector;
        id alert = self;
        void *context = contextInfo;
        [invocation setArgument:&alert atIndex:2];
        [invocation setArgument:&response atIndex:3];
        [invocation setArgument:&context atIndex:4];
        [invocation invoke];
    }];
}

@end
