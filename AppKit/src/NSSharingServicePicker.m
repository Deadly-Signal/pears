// SPDX-License-Identifier: MIT
#import <AppKit/NSSharingServicePicker.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char PearsSharingPickerItemsKey;
static char PearsSharingPickerDelegateKey;
static char PearsSharingPickerClosedKey;

@interface NSSharingServicePicker ()
- (void)_queryServices;
- (void)showPickerFromMenuItem:(id)sender;
- (void)_serviceSelected:(id)sender;
@end

@implementation NSSharingServicePicker

- (instancetype)initWithItems:(NSArray *)items
{
    self = [super init];
    if (self != nil) {
        _reserved = self;
        objc_setAssociatedObject(self, &PearsSharingPickerItemsKey,
                                 [items copy] ?: @[], OBJC_ASSOCIATION_COPY_NONATOMIC);
        [self _queryServices];
    }
    return self;
}

- (void)_queryServices
{
    NSArray *items = objc_getAssociatedObject(self, &PearsSharingPickerItemsKey);
    NSArray *proposed = [NSSharingService sharingServicesForItems:items];
    NSMutableArray *available = [NSMutableArray array];
    for (NSSharingService *service in _applicationServices ?: @[])
        if ([service canPerformWithItems:items])
            [available addObject:service];
    for (NSSharingService *service in proposed)
        if (![available containsObject:service])
            [available addObject:service];
    id delegate = self.delegate;
    SEL selector = @selector(sharingServicePicker:sharingServicesForItems:proposedSharingServices:);
    if ([delegate respondsToSelector:selector]) {
        NSArray *(*invoke)(id, SEL, id, id, id) = (NSArray *(*)(id, SEL, id, id, id))objc_msgSend;
        NSArray *replacement = invoke(delegate, selector, self, items, available);
        if ([replacement isKindOfClass:[NSArray class]])
            available = [replacement mutableCopy];
    }
    NSMutableArray *filtered = [NSMutableArray array];
    for (NSSharingService *service in available) {
        if (![service isKindOfClass:[NSSharingService class]] ||
            ![service canPerformWithItems:items])
            continue;
        if (service.name == nil || ![_excludedSharingServiceNames containsObject:service.name])
            [filtered addObject:service];
    }
    shareServices = [filtered copy];
    mainServices = shareServices;
}

- (id)delegate { return objc_getAssociatedObject(self, &PearsSharingPickerDelegateKey); }
- (void)setDelegate:(id)value { objc_setAssociatedObject(self, &PearsSharingPickerDelegateKey, value, OBJC_ASSOCIATION_ASSIGN); }
- (NSArray *)applicationServices { return _applicationServices; }
- (void)setApplicationServices:(NSArray *)value { _applicationServices = [value copy]; [self _queryServices]; }
- (NSArray *)excludedSharingServiceNames { return _excludedSharingServiceNames; }
- (void)setExcludedSharingServiceNames:(NSArray *)value { _excludedSharingServiceNames = [value copy]; [self _queryServices]; }
- (NSDictionary *)shareKitInfo { return _shareKitInfo; }
- (void)setShareKitInfo:(NSDictionary *)value { _shareKitInfo = [value copy]; }

- (NSMenuItem *)standardShareMenuItem
{
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:@"Share…" action:@selector(showPickerFromMenuItem:) keyEquivalent:@""];
    item.target = self;
    return item;
}

- (void)showPickerFromMenuItem:(id)sender
{
    (void)sender;
    [self showRelativeToRect:NSZeroRect ofView:owner preferredEdge:0];
}

- (void)showRelativeToRect:(NSRect)rect ofView:(NSView *)view preferredEdge:(unsigned long long)edge
{
    (void)rect; (void)edge;
    // TODO: Present through the native popover/menu backend when one is
    // available; retain state and menu fallback for headless implementations.
    owner = view;
    objc_setAssociatedObject(self, &PearsSharingPickerClosedKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _queryServices];
}

- (void)showPopoverRelativeToRect:(NSRect)rect ofView:(NSView *)view preferredEdge:(unsigned long long)edge completion:(void (^)(void))completion
{
    [self showRelativeToRect:rect ofView:view preferredEdge:edge];
    if (completion != nil) completion();
}

- (void)close
{
    if ([objc_getAssociatedObject(self, &PearsSharingPickerClosedKey) boolValue])
        return;
    objc_setAssociatedObject(self, &PearsSharingPickerClosedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    owner = nil;
}
- (void)hide { [self close]; }

- (void)getMenuWithCompletion:(void (^)(id))completion
{
    if (completion == nil)
        return;
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@""];
    for (NSSharingService *service in shareServices) {
        NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:service.menuItemTitle action:@selector(_serviceSelected:) keyEquivalent:@""];
        item.target = self;
        item.representedObject = service;
        [menu addItem:item];
    }
    if (shareServices.count == 0) {
        NSMenuItem *empty = [[NSMenuItem alloc] initWithTitle:@"No Sharing Services Available"
                                                       action:NULL keyEquivalent:@""];
        empty.enabled = NO;
        [menu addItem:empty];
    }
    completion(menu);
}

- (void)_serviceSelected:(id)sender
{
    NSSharingService *service = [sender respondsToSelector:@selector(representedObject)] ? [sender representedObject] : nil;
    if (service == nil)
        return;
    id delegate = self.delegate;
    SEL delegateSelector = @selector(sharingServicePicker:delegateForSharingService:);
    if ([delegate respondsToSelector:delegateSelector]) {
        id (*invoke)(id, SEL, id, id) = (id (*)(id, SEL, id, id))objc_msgSend;
        service.delegate = invoke(delegate, delegateSelector, self, service);
    }
    SEL chooseSelector = @selector(sharingServicePicker:didChooseSharingService:);
    if ([delegate respondsToSelector:chooseSelector])
        ((void (*)(id, SEL, id, id))objc_msgSend)(delegate, chooseSelector, self, service);
    [service performWithItems:objc_getAssociatedObject(self, &PearsSharingPickerItemsKey)];
    [self close];
}
@end
