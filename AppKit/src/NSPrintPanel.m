// SPDX-License-Identifier: MIT
#import <AppKit/NSPrintPanel.h>
#import <AppKit/NSPrintInfo.h>
#import <AppKit/NSViewController.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <Foundation/NSInvocation.h>
#include <string.h>

static char PearsPrintPanelExtraKey;
@interface PearsPrintPanelExtras : NSObject
@property (copy) NSString *title;
@property (copy) NSString *prompt;
@property (copy) NSString *helpLink;
@property (copy) NSString *name;
@end
@implementation PearsPrintPanelExtras
@end
static PearsPrintPanelExtras *PearsExtras(NSPrintPanel *panel, BOOL create) {
    PearsPrintPanelExtras *extras = objc_getAssociatedObject(panel, &PearsPrintPanelExtraKey);
    if (!extras && create) { extras = [[PearsPrintPanelExtras alloc] init]; objc_setAssociatedObject(panel, &PearsPrintPanelExtraKey, extras, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
    return extras;
}
@implementation NSPrintPanel
+ (instancetype)printPanel { return [[self alloc] init]; }
- (instancetype)init {
    self = [super init];
    if (self) _accessoryControllers = [[NSMutableArray alloc] init];
    return self;
}
- (NSArray *)accessoryControllers { return [_accessoryControllers copy]; }
- (NSUInteger)options { return (NSUInteger)_options; }
- (void)setOptions:(NSUInteger)value { _options = (NSInteger)value; }
- (NSString *)defaultButtonTitle { return _defaultButtonTitle; }
- (void)setDefaultButtonTitle:(NSString *)value { if (_defaultButtonTitle != value) { _defaultButtonTitle = [value copy]; } }
- (NSString *)helpAnchor { return _helpAnchor; }
- (void)setHelpAnchor:(NSString *)value { if (_helpAnchor != value) { _helpAnchor = [value copy]; } }
- (NSString *)jobStyleHint { return _jobStyleHint; }
- (void)setJobStyleHint:(NSString *)value { if (_jobStyleHint != value) { _jobStyleHint = [value copy]; } }
- (NSString *)title { return PearsExtras(self, NO).title; }
- (void)setTitle:(NSString *)value { PearsExtras(self, YES).title = value; }
- (NSString *)prompt { return PearsExtras(self, NO).prompt; }
- (void)setPrompt:(NSString *)value { PearsExtras(self, YES).prompt = value; }
- (NSString *)helpLink { return PearsExtras(self, NO).helpLink; }
- (void)setHelpLink:(NSString *)value { PearsExtras(self, YES).helpLink = value; }
- (NSString *)name { return PearsExtras(self, NO).name; }
- (void)setName:(NSString *)value { PearsExtras(self, YES).name = value; }
- (NSPrintInfo *)printInfo { return _presentedPrintInfo ?: _originalPrintInfo; }
- (void)addAccessoryController:(NSViewController *)controller { if (controller && ![_accessoryControllers containsObject:controller]) [_accessoryControllers addObject:controller]; }
- (void)removeAccessoryController:(NSViewController *)controller { if (controller) [_accessoryControllers removeObject:controller]; }
- (void)_setOriginalPrintInfo:(NSPrintInfo *)info {
    _originalPrintInfo = [info copy];
    _presentedPrintInfo = nil;
}
- (void)setPrintInfo:(NSPrintInfo *)info {
    _presentedPrintInfo = [info copy];
}
- (void)updateFromPrintInfo {
    _presentedPrintInfo = [_originalPrintInfo copy];
    if ([_presentedPrintInfo respondsToSelector:@selector(setUpPrintOperationDefaultValues)])
        ((void (*)(id, SEL))objc_msgSend)(_presentedPrintInfo, @selector(setUpPrintOperationDefaultValues));
}
- (void)finalWritePrintInfo {
    if (_originalPrintInfo == nil || _presentedPrintInfo == nil)
        return;
    if ([_presentedPrintInfo respondsToSelector:@selector(dictionary)] &&
        [_originalPrintInfo respondsToSelector:@selector(setDictionary:)]) {
        id settings = ((id (*)(id, SEL))objc_msgSend)(_presentedPrintInfo, @selector(dictionary));
        ((void (*)(id, SEL, id))objc_msgSend)(_originalPrintInfo, @selector(setDictionary:), settings);
    }
}
- (void)_deprecatedSetAccessoryView:(id)view {
    if (view == nil) {
        [_accessoryControllers removeAllObjects];
        return;
    }
    NSViewController *controller = [[NSViewController alloc] init];
    if ([controller respondsToSelector:@selector(setView:)])
        ((void (*)(id, SEL, id))objc_msgSend)(controller, @selector(setView:), view);
    [_accessoryControllers removeAllObjects];
    [self addAccessoryController:controller];
}
- (id)_deprecatedAccessoryView {
    id controller = [_accessoryControllers firstObject];
    return [controller respondsToSelector:@selector(view)]
        ? ((id (*)(id, SEL))objc_msgSend)(controller, @selector(view)) : nil;
}
- (void)setAccessoryView:(id)view { [self _deprecatedSetAccessoryView:view]; }
- (id)accessoryView { return [self _deprecatedAccessoryView]; }
- (void)_setPrintOperation:(id)operation { _printOperation = operation; }
- (void)_setThumbnailView:(id)view { _thumbnailView = view; }
- (id)_thumbnailView { return _thumbnailView; }
- (void)pickedAllPages:(id)sender { (void)sender; }
- (void)pickedButton:(id)sender { (void)sender; }
- (void)pickedLayoutList:(id)sender { (void)sender; }
- (void)reload {
    for (id controller in _accessoryControllers) {
        SEL refresh = NSSelectorFromString(@"reload");
        if ([controller respondsToSelector:refresh])
            ((void (*)(id, SEL))objc_msgSend)(controller, refresh);
    }
}
- (NSInteger)runModalWithPrintInfo:(NSPrintInfo *)info {
    [self _setOriginalPrintInfo:info];
    [self updateFromPrintInfo];
    SEL run = @selector(runModal);
    if ([self respondsToSelector:run] && class_getMethodImplementation([self class], run) !=
        class_getMethodImplementation([NSPrintPanel class], run))
    {
        NSInteger response = ((NSInteger (*)(id, SEL))objc_msgSend)(self, run);
        if (response == 1)
            [self finalWritePrintInfo];
        _presentedPrintInfo = nil;
        return response;
    }
    // A host without a print-panel presenter cannot accept settings. Return
    // AppKit's cancel response rather than pretending a print was accepted.
    _presentedPrintInfo = nil;
    return 0;
}
- (NSInteger)runModalUsingPrintInfo:(NSPrintInfo *)info {
    return [self runModalWithPrintInfo:info];
}
- (NSInteger)runModal {
    // No implicit native UI is available in this implementation. Subclasses
    // can provide a presenter by overriding this method.
    return 0;
}
- (void)beginSheetUsingPrintInfo:(NSPrintInfo *)info onWindow:(id)window completionHandler:(id)handler {
    (void)window;
    [self _setOriginalPrintInfo:info];
    [self updateFromPrintInfo];
    // No host sheet presenter is installed. Complete synchronously as a
    // cancellation and discard the temporary settings copy.
    _presentedPrintInfo = nil;
    if (handler != nil) ((void (^)(NSInteger))handler)(0);
}
- (void)beginSheetWithPrintInfo:(NSPrintInfo *)info modalForWindow:(id)window delegate:(id)delegate didEndSelector:(SEL)selector contextInfo:(void *)contextInfo {
    [self beginSheetUsingPrintInfo:info onWindow:window completionHandler:^(NSInteger response) {
        if (delegate == nil || selector == NULL || ![delegate respondsToSelector:selector])
            return;
        NSMethodSignature *signature = [delegate methodSignatureForSelector:selector];
        if (signature == nil || signature.numberOfArguments != 5 ||
            strcmp(signature.methodReturnType, @encode(void)) != 0 ||
            strcmp([signature getArgumentTypeAtIndex:2], @encode(id)) != 0 ||
            strcmp([signature getArgumentTypeAtIndex:3], @encode(NSInteger)) != 0 ||
            strcmp([signature getArgumentTypeAtIndex:4], @encode(void *)) != 0)
            return;
        NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
        invocation.target = delegate;
        invocation.selector = selector;
        id panel = self;
        void *context = contextInfo;
        [invocation setArgument:&panel atIndex:2];
        [invocation setArgument:&response atIndex:3];
        [invocation setArgument:&context atIndex:4];
        [invocation invoke];
    }];
}
@end
