// SPDX-License-Identifier: MIT
#import <AppKit/NSPageLayout.h>
#import <AppKit/NSPrintInfo.h>
#import <dispatch/dispatch.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char PearsPagePrintInfoKey;
static char PearsPageAccessoryViewKey;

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
    // TODO: Present the page-layout dialog and return its actual modal response.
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
}

- (void)removeAccessoryController:(id)controller
{
    if (controller == nil || _accessoryControllers == nil)
        return;
    [_accessoryControllers removeObject:controller];
}

- (void)beginSheetUsingPrintInfo:(NSPrintInfo *)info on:(id)on completionHandler:(id)handler
{
    [self beginSheetUsingPrintInfo:info onWindow:on completionHandler:handler];
}

- (void)beginSheetUsingPrintInfo:(NSPrintInfo *)info onWindow:(id)window completionHandler:(id)handler
{
    _presentedPrintInfo = info;
    // TODO: Render a sheet and invoke completionHandler after its real response.
    (void)window;
    (void)handler;
}

- (void)beginSheetWithPrintInfo:(NSPrintInfo *)info modalForWindow:(id)window delegate:(id)delegate didEndSelector:(SEL)selector contextInfo:(void *)contextInfo
{
    _presentedPrintInfo = info;
    // TODO: Render a sheet and send the delegate's completion callback.
    (void)window;
    (void)delegate;
    (void)selector;
    (void)contextInfo;
}

- (void)readPrintInfo
{
    _presentedPrintInfo = PearsPageLayoutCopyPrintInfo(_originalPrintInfo);
    if (_presentedPrintInfo == nil)
        return;

}

- (void)writePrintInfo
{
    id original = _originalPrintInfo;
    id presented = _presentedPrintInfo;
    if (original == nil || presented == nil)
        return;

    SEL dictionarySelector = @selector(dictionary);
    SEL setDictionarySelector = @selector(setDictionary:);
    if ([original respondsToSelector:setDictionarySelector] &&
        [presented respondsToSelector:dictionarySelector]) {
        id dictionary = ((id (*)(id, SEL))objc_msgSend)(presented, dictionarySelector);
        if ([dictionary isKindOfClass:[NSDictionary class]])
            ((void (*)(id, SEL, id))objc_msgSend)(original, setDictionarySelector, dictionary);
    } else {
        // TODO: Preserve value updates for non-NSPrintInfo copyable objects.
        _originalPrintInfo = PearsPageLayoutCopyPrintInfo(presented);
    }

}

- (void)convertOldFactor:(float *)oldFactor newFactor:(float *)newFactor
{
    if (oldFactor != NULL)
        *oldFactor = 1.0f;
    if (newFactor != NULL)
        *newFactor = 1.0f;
}
@end
