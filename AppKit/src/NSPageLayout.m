// SPDX-License-Identifier: MIT
#import <AppKit/NSPageLayout.h>
#import <dispatch/dispatch.h>
#import <objc/runtime.h>

static char PearsPagePrintInfoKey;
static char PearsPageAccessoryControllersKey;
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
    (void)PearsPageAccessoryControllersKey;
    return _accessoryControllers ?: @[];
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
    if (controller == nil || [self.accessoryControllers containsObject:controller])
        return;
    NSMutableArray *controllers = [self.accessoryControllers mutableCopy];
    [controllers addObject:controller];
    _accessoryControllers = [controllers copy];
}

- (void)removeAccessoryController:(id)controller
{
    if (controller == nil || ![self.accessoryControllers containsObject:controller])
        return;
    NSMutableArray *controllers = [self.accessoryControllers mutableCopy];
    [controllers removeObject:controller];
    _accessoryControllers = [controllers copy];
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
}

- (void)writePrintInfo
{
    _originalPrintInfo = PearsPageLayoutCopyPrintInfo(_presentedPrintInfo);
}
@end
