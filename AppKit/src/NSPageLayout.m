// SPDX-License-Identifier: MIT
#import <AppKit/NSPageLayout.h>
#import <AppKit/NSPrintInfo.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSPanel.h>
#import <AppKit/NSView.h>
#import <AppKit/NSButton.h>
#import <Foundation/NSInvocation.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSString.h>
#import <CoreFoundation/CoreFoundation.h>
#import <dispatch/dispatch.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <dlfcn.h>

static char PearsPagePrintInfoKey;
static char PearsPageAccessoryViewKey;
static char PearsPageLayoutPanelKey;
static char PearsPageLayoutPaperButtonKey;
static char PearsPageLayoutOrientationButtonKey;
static char PearsPageLayoutPrinterButtonKey;

static NSArray *PearsPaperNamesForInfo(id info)
{
    id printer = [info respondsToSelector:@selector(printer)]
        ? ((id (*)(id, SEL))objc_msgSend)(info, @selector(printer)) : nil;
    SEL nativePrinterSelector = NSSelectorFromString(@"PMPrinter");
    if (![printer respondsToSelector:nativePrinterSelector])
        return nil;
    typedef int (*GetPaperList)(void *, void **);
    typedef int (*GetPaperName)(void *, void **);
    GetPaperList getPaperList = (GetPaperList)dlsym(
        RTLD_DEFAULT, "PMPrinterGetPaperList");
    GetPaperName getPaperName = (GetPaperName)dlsym(
        RTLD_DEFAULT, "PMPaperGetName");
    if (getPaperList == NULL || getPaperName == NULL)
        return nil;
    void *nativePrinter =
        ((void *(*)(id, SEL))objc_msgSend)(printer, nativePrinterSelector);
    CFArrayRef nativePapers = NULL;
    if (nativePrinter == NULL ||
        getPaperList(nativePrinter, (void **)&nativePapers) != 0 ||
        nativePapers == NULL)
        return nil;

    NSMutableArray *names = [NSMutableArray array];
    for (CFIndex index = 0; index < CFArrayGetCount(nativePapers); ++index) {
        void *paper = (void *)CFArrayGetValueAtIndex(nativePapers, index);
        void *nativeName = NULL;
        if (paper != NULL && getPaperName(paper, &nativeName) == 0 &&
            nativeName != NULL) {
            id name = (__bridge id)nativeName;
            if ([name isKindOfClass:[NSString class]] &&
                ![names containsObject:name])
                [names addObject:name];
        }
    }
    return names.count != 0 ? names : nil;
}

static NSArray *PearsFallbackPaperNames(id info)
{
    // Standard sizes remain usable when Core Printing is not installed (for
    // example on the pearOS host). Keep a custom/current paper in the cycle so
    // the fallback never silently changes a user-defined format.
    NSMutableArray *names = [NSMutableArray arrayWithObjects:
        @"Letter", @"Legal", @"A4", @"A3", nil];
    NSString *current = [info respondsToSelector:@selector(paperName)]
        ? ((id (*)(id, SEL))objc_msgSend)(info, @selector(paperName)) : nil;
    if ([current isKindOfClass:[NSString class]] && current.length != 0 &&
        ![names containsObject:current])
        [names addObject:current];
    return names;
}

@interface NSPageLayout (PearsControls)
- (void)_cyclePaper:(id)sender;
- (void)_toggleOrientation:(id)sender;
- (void)_cyclePrinter:(id)sender;
- (void)_refreshPageControls;
@end

static NSWindow *PearsPageLayoutPanel(NSPageLayout *layout)
{
    NSWindow *panel = objc_getAssociatedObject(layout, &PearsPageLayoutPanelKey);
    if (panel != nil)
        return panel;
    NSPanel *created = [[NSPanel alloc]
        initWithContentRect:NSMakeRect(0.0, 0.0, 560.0, 420.0)
                  styleMask:NSWindowStyleMaskTitled
                    backing:2 defer:NO];
    if (created == nil)
        return nil;
    created.title = @"Page Setup";
    NSView *content = [[NSView alloc] initWithFrame:NSMakeRect(0.0, 0.0, 560.0, 420.0)];
    NSButton *paperButton = [[NSButton alloc]
        initWithFrame:NSMakeRect(20.0, 20.0, 150.0, 30.0)];
    paperButton.title = @"Paper: Letter";
    paperButton.target = layout;
    paperButton.action = @selector(_cyclePaper:);
    [content addSubview:paperButton];
    NSButton *orientationButton = [[NSButton alloc]
        initWithFrame:NSMakeRect(180.0, 20.0, 150.0, 30.0)];
    orientationButton.title = @"Portrait";
    orientationButton.target = layout;
    orientationButton.action = @selector(_toggleOrientation:);
    [content addSubview:orientationButton];
    NSButton *printerButton = [[NSButton alloc]
        initWithFrame:NSMakeRect(340.0, 20.0, 190.0, 30.0)];
    printerButton.title = @"Printer";
    printerButton.target = layout;
    printerButton.action = @selector(_cyclePrinter:);
    [content addSubview:printerButton];
    objc_setAssociatedObject(layout, &PearsPageLayoutPaperButtonKey, paperButton,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(layout, &PearsPageLayoutOrientationButtonKey,
                             orientationButton, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(layout, &PearsPageLayoutPrinterButtonKey, printerButton,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    id accessory = objc_getAssociatedObject(layout, &PearsPageAccessoryViewKey);
    if ([accessory isKindOfClass:[NSView class]]) {
        NSRect frame = [(NSView *)accessory frame];
        if (frame.size.width > 0.0 && frame.size.height > 0.0)
            [(NSView *)accessory setFrame:NSMakeRect(20.0, 64.0,
                fmin(frame.size.width, 520.0), fmin(frame.size.height, 320.0))];
        [content addSubview:accessory];
    }
    for (id controller in layout.accessoryControllers) {
        SEL viewSelector = @selector(view);
        id accessoryView = [controller respondsToSelector:viewSelector]
            ? ((id (*)(id, SEL))objc_msgSend)(controller, viewSelector) : nil;
        if ([accessoryView isKindOfClass:[NSView class]] &&
            [(NSView *)accessoryView superview] == nil)
            [content addSubview:accessoryView];
    }
    [created setContentView:content];
    objc_setAssociatedObject(layout, &PearsPageLayoutPanelKey, created,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return created;
}

static id PearsPageLayoutCopyPrintInfo(id info)
{
    if ([info respondsToSelector:@selector(copy)])
        return [info copy];
    return info;
}

@interface NSPageLayout ()
- (void)_setOriginalPrintInfo:(NSPrintInfo *)info;
@end

@implementation NSPageLayout

+ (instancetype)pageLayout
{
    static NSPageLayout *sharedLayout;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedLayout = [[self alloc] init];
    });
    return sharedLayout;
}

- (NSArray *)accessoryControllers
{
    return [_accessoryControllers copy] ?: @[];
}

- (NSPrintInfo *)printInfo
{
    (void)PearsPagePrintInfoKey;
    return _presentedPrintInfo ?: _originalPrintInfo;
}

- (long long)runModal { return [self runModalUsingPrintInfo:self.printInfo]; }

- (long long)runModalUsingPrintInfo:(NSPrintInfo *)info
{
    [self _setOriginalPrintInfo:info];
    [self readPrintInfo];
    NSWindow *window = PearsPageLayoutPanel(self);
    [self _refreshPageControls];
    if (window != nil && [window respondsToSelector:@selector(makeKeyAndOrderFront:)])
        [window makeKeyAndOrderFront:nil];
    NSApplication *application = [NSApplication sharedApplication];
    SEL runSelector = @selector(runModalForWindow:);
    if (window != nil && [application respondsToSelector:runSelector])
        return ((long long (*)(id, SEL, id))objc_msgSend)(application, runSelector, window);
    return 0;
}

- (void)_setOriginalPrintInfo:(NSPrintInfo *)info
{
    _originalPrintInfo = info;
    _presentedPrintInfo = nil;
}

- (void)_clearPerPanelIvars
{
    _windowController = nil;
    _presentedPrintInfo = nil;
    objc_setAssociatedObject(self, &PearsPageAccessoryViewKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsPageLayoutPanelKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsPageLayoutPaperButtonKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsPageLayoutOrientationButtonKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsPageLayoutPrinterButtonKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (long long)runModalWithPrintInfo:(NSPrintInfo *)info
{
    return [self runModalUsingPrintInfo:info];
}

- (void)setAccessoryView:(id)view
{
    objc_setAssociatedObject(self, &PearsPageAccessoryViewKey, view, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (id)accessoryView
{
    return objc_getAssociatedObject(self, &PearsPageAccessoryViewKey);
}

- (void)addAccessoryController:(id)controller
{
    if (controller == nil)
        return;
    if (_accessoryControllers == nil)
        _accessoryControllers = [[NSMutableArray alloc] init];
    if (![_accessoryControllers containsObject:controller])
        [_accessoryControllers addObject:controller];
    id panel = objc_getAssociatedObject(self, &PearsPageLayoutPanelKey);
    id content = [panel respondsToSelector:@selector(contentView)]
        ? ((id (*)(id, SEL))objc_msgSend)(panel, @selector(contentView)) : nil;
    id accessoryView = [controller respondsToSelector:@selector(view)]
        ? ((id (*)(id, SEL))objc_msgSend)(controller, @selector(view)) : nil;
    if ([content respondsToSelector:@selector(addSubview:)] &&
        [accessoryView isKindOfClass:[NSView class]] &&
        [(NSView *)accessoryView superview] == nil)
        ((void (*)(id, SEL, id))objc_msgSend)(content, @selector(addSubview:),
                                             accessoryView);
}

- (void)removeAccessoryController:(id)controller
{
    if (controller == nil || _accessoryControllers == nil)
        return;
    [_accessoryControllers removeObject:controller];
    id accessoryView = [controller respondsToSelector:@selector(view)]
        ? ((id (*)(id, SEL))objc_msgSend)(controller, @selector(view)) : nil;
    id panel = objc_getAssociatedObject(self, &PearsPageLayoutPanelKey);
    id content = [panel respondsToSelector:@selector(contentView)]
        ? ((id (*)(id, SEL))objc_msgSend)(panel, @selector(contentView)) : nil;
    SEL remove = @selector(removeFromSuperview);
    if ([accessoryView respondsToSelector:remove] &&
        [accessoryView respondsToSelector:@selector(superview)] &&
        ((id (*)(id, SEL))objc_msgSend)(accessoryView, @selector(superview)) == content)
        ((void (*)(id, SEL))objc_msgSend)(accessoryView, remove);
}

- (void)beginSheetUsingPrintInfo:(NSPrintInfo *)info on:(id)on completionHandler:(id)handler
{
    [self beginSheetUsingPrintInfo:info onWindow:on completionHandler:handler];
}

- (void)beginSheetUsingPrintInfo:(NSPrintInfo *)info onWindow:(id)window completionHandler:(id)handler
{
    [self _setOriginalPrintInfo:info];
    [self readPrintInfo];
    id panel = PearsPageLayoutPanel(self);
    [self _refreshPageControls];
    if (window != nil && panel != nil &&
        [window respondsToSelector:@selector(beginSheet:completionHandler:)]) {
        void (^finished)(NSInteger) = ^(NSInteger response) {
            if (response == 1)
                [self writePrintInfo];
            _presentedPrintInfo = nil;
            if (handler != nil)
                ((void (^)(NSInteger))handler)(response);
        };
        ((void (*)(id, SEL, id, id))objc_msgSend)(
            window, @selector(beginSheet:completionHandler:), panel, finished);
    } else if (panel != nil && [panel respondsToSelector:@selector(makeKeyAndOrderFront:)]) {
        NSApplication *application = [NSApplication sharedApplication];
        SEL runSelector = @selector(runModalForWindow:);
        if ([application respondsToSelector:runSelector]) {
            long long response = ((long long (*)(id, SEL, id))objc_msgSend)(
                application, runSelector, panel);
            if (response == 1)
                [self writePrintInfo];
            _presentedPrintInfo = nil;
            if (handler != nil)
                ((void (^)(NSInteger))handler)(response);
        } else {
            [panel makeKeyAndOrderFront:nil];
        }
    }
}

- (void)beginSheetWithPrintInfo:(NSPrintInfo *)info modalForWindow:(id)window delegate:(id)delegate didEndSelector:(SEL)selector contextInfo:(void *)contextInfo
{
    [self beginSheetUsingPrintInfo:info onWindow:window completionHandler:
        ^(NSInteger response) {
            if (delegate != nil && selector != NULL &&
                [delegate respondsToSelector:selector]) {
                NSMethodSignature *signature = [delegate methodSignatureForSelector:selector];
                if (signature != nil && [signature numberOfArguments] == 4) {
                    NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
                    [invocation setTarget:delegate];
                    [invocation setSelector:selector];
                    [invocation setArgument:&response atIndex:2];
                    void *callbackContext = contextInfo;
                    [invocation setArgument:&callbackContext atIndex:3];
                    [invocation invoke];
                }
            }
        }];
}

- (void)readPrintInfo
{
    _presentedPrintInfo = PearsPageLayoutCopyPrintInfo(_originalPrintInfo);
    if (_presentedPrintInfo == nil)
        return;

    SEL defaultsSelector = @selector(setUpPrintOperationDefaultValues);
    if ([_presentedPrintInfo respondsToSelector:defaultsSelector])
        ((void (*)(id, SEL))objc_msgSend)(_presentedPrintInfo, defaultsSelector);
    SEL selector = @selector(readPrintInfo);
    if ([_presentedPrintInfo respondsToSelector:selector])
        ((void (*)(id, SEL))objc_msgSend)(_presentedPrintInfo, selector);
    SEL pageFormatSelector = @selector(updateFromPMPageFormat);
    if ([_presentedPrintInfo respondsToSelector:pageFormatSelector])
        ((void (*)(id, SEL))objc_msgSend)(_presentedPrintInfo, pageFormatSelector);
    SEL settingsSelector = @selector(updateFromPMPrintSettings);
    if ([_presentedPrintInfo respondsToSelector:settingsSelector])
        ((void (*)(id, SEL))objc_msgSend)(_presentedPrintInfo, settingsSelector);
    [self _refreshPageControls];
}

- (void)writePrintInfo
{
    id original = _originalPrintInfo;
    id presented = _presentedPrintInfo;
    if (original == nil || presented == nil)
        return;

    SEL selector = @selector(writePrintInfo);
    if ([presented respondsToSelector:selector])
        ((void (*)(id, SEL))objc_msgSend)(presented, selector);
    SEL pageFormatSelector = @selector(updateFromPMPageFormat);
    if ([presented respondsToSelector:pageFormatSelector])
        ((void (*)(id, SEL))objc_msgSend)(presented, pageFormatSelector);
    SEL settingsSelector = @selector(updateFromPMPrintSettings);
    if ([presented respondsToSelector:settingsSelector])
        ((void (*)(id, SEL))objc_msgSend)(presented, settingsSelector);
    SEL dictionarySelector = @selector(dictionary);
    SEL setDictionarySelector = @selector(setDictionary:);
    if ([original respondsToSelector:setDictionarySelector] &&
        [presented respondsToSelector:dictionarySelector]) {
        id values = ((id (*)(id, SEL))objc_msgSend)(presented, dictionarySelector);
        ((void (*)(id, SEL, id))objc_msgSend)(original, setDictionarySelector, values);
    } else if ([original respondsToSelector:selector]) {
        ((void (*)(id, SEL))objc_msgSend)(original, selector);
    }
}

- (void)convertOldFactor:(float *)oldFactor newFactor:(float *)newFactor
{
    if (oldFactor != NULL)
        *oldFactor = 1.0f;
    if (newFactor != NULL)
        *newFactor = 1.0f;
}

- (void)_refreshPageControls
{
    id info = self.printInfo;
    if (info == nil)
        return;
    id paperButton = objc_getAssociatedObject(self, &PearsPageLayoutPaperButtonKey);
    id orientationButton =
        objc_getAssociatedObject(self, &PearsPageLayoutOrientationButtonKey);
    id printerButton = objc_getAssociatedObject(self, &PearsPageLayoutPrinterButtonKey);
    NSString *paper = [info respondsToSelector:@selector(paperName)]
        ? ((id (*)(id, SEL))objc_msgSend)(info, @selector(paperName)) : nil;
    NSInteger orientation = [info respondsToSelector:@selector(orientation)]
        ? ((NSInteger (*)(id, SEL))objc_msgSend)(info, @selector(orientation)) : 0;
    if (paperButton != nil && [paperButton respondsToSelector:@selector(setTitle:)])
        ((void (*)(id, SEL, id))objc_msgSend)(paperButton, @selector(setTitle:),
            [NSString stringWithFormat:@"Paper: %@", paper ?: @"Custom"]);
    if (orientationButton != nil &&
        [orientationButton respondsToSelector:@selector(setTitle:)])
        ((void (*)(id, SEL, id))objc_msgSend)(orientationButton, @selector(setTitle:),
            orientation == 1 ? @"Landscape" : @"Portrait");
    id printer = [info respondsToSelector:@selector(printer)]
        ? ((id (*)(id, SEL))objc_msgSend)(info, @selector(printer)) : nil;
    id printerName = [printer respondsToSelector:@selector(name)]
        ? ((id (*)(id, SEL))objc_msgSend)(printer, @selector(name)) : nil;
    if (printerButton != nil && [printerButton respondsToSelector:@selector(setTitle:)])
        ((void (*)(id, SEL, id))objc_msgSend)(printerButton, @selector(setTitle:),
            [NSString stringWithFormat:@"Printer: %@", printerName ?: @"Default"]);
}

- (void)_cyclePaper:(id)sender
{
    (void)sender;
    id info = self.printInfo;
    if (![info respondsToSelector:@selector(setPaperName:)])
        return;
    NSString *name = [info respondsToSelector:@selector(paperName)]
        ? ((id (*)(id, SEL))objc_msgSend)(info, @selector(paperName)) : nil;
    NSArray *nativeNames = PearsPaperNamesForInfo(info);
    if (nativeNames.count > 0) {
        NSUInteger index = name != nil ? [nativeNames indexOfObject:name] : NSNotFound;
        NSUInteger nextIndex = index == NSNotFound ? 0 :
            (index + 1) % nativeNames.count;
        ((void (*)(id, SEL, id))objc_msgSend)(
            info, @selector(setPaperName:), nativeNames[nextIndex]);
        [self _refreshPageControls];
        return;
    }
    NSArray *fallbackNames = PearsFallbackPaperNames(info);
    NSUInteger index = name != nil ? [fallbackNames indexOfObject:name] : NSNotFound;
    NSUInteger nextIndex = index == NSNotFound ? 0 :
        (index + 1) % fallbackNames.count;
    ((void (*)(id, SEL, id))objc_msgSend)(
        info, @selector(setPaperName:), fallbackNames[nextIndex]);
    [self _refreshPageControls];
}

- (void)_cyclePrinter:(id)sender
{
    (void)sender;
    id info = self.printInfo;
    Class printerClass = NSClassFromString(@"NSPrinter");
    SEL namesSelector = @selector(printerNames);
    SEL factorySelector = @selector(printerWithName:);
    if (![info respondsToSelector:@selector(setPrinter:)] ||
        ![printerClass respondsToSelector:namesSelector] ||
        ![printerClass respondsToSelector:factorySelector])
        return;
    id namesValue = ((id (*)(id, SEL))objc_msgSend)(printerClass, namesSelector);
    if (![namesValue isKindOfClass:[NSArray class]] || [namesValue count] == 0)
        return;
    NSArray *names = namesValue;
    NSMutableArray *validNames = [NSMutableArray arrayWithCapacity:names.count];
    for (id name in names)
        if ([name isKindOfClass:[NSString class]] && [name length] != 0)
            [validNames addObject:name];
    if (validNames.count == 0)
        return;
    id current = [info respondsToSelector:@selector(printer)]
        ? ((id (*)(id, SEL))objc_msgSend)(info, @selector(printer)) : nil;
    id currentName = [current respondsToSelector:@selector(name)]
        ? ((id (*)(id, SEL))objc_msgSend)(current, @selector(name)) : nil;
    NSUInteger index = currentName != nil
        ? [validNames indexOfObject:currentName] : NSNotFound;
    NSUInteger nextIndex = index == NSNotFound ? 0 : (index + 1) % validNames.count;
    id selected = ((id (*)(id, SEL, id))objc_msgSend)(
        printerClass, factorySelector, validNames[nextIndex]);
    if (selected != nil)
        ((void (*)(id, SEL, id))objc_msgSend)(info, @selector(setPrinter:), selected);
    [self _refreshPageControls];
}

- (void)_toggleOrientation:(id)sender
{
    (void)sender;
    id info = self.printInfo;
    if (![info respondsToSelector:@selector(setOrientation:)])
        return;
    NSInteger orientation = [info respondsToSelector:@selector(orientation)]
        ? ((NSInteger (*)(id, SEL))objc_msgSend)(info, @selector(orientation)) : 0;
    ((void (*)(id, SEL, NSInteger))objc_msgSend)(
        info, @selector(setOrientation:), orientation == 0 ? 1 : 0);
    [self _refreshPageControls];
}
@end
