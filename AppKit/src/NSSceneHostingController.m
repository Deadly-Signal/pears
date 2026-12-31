// SPDX-License-Identifier: MIT
#import <AppKit/NSSceneHostingController.h>
#import <AppKit/NSScene.h>
#import <AppKit/NSSceneHostingView.h>
#import <Foundation/NSString.h>
#import <objc/message.h>
#import <objc/runtime.h>

@interface NSSceneHostingView (PearsSceneLifecycle)
- (void)sceneDidInvalidate:(id)value withContext:(id)context;
@end

static char PearsSceneHostingIdentifierKey;
static char PearsSceneHostingDelegateKey;

@implementation NSSceneHostingController
+ (BOOL)_wantsScene:(id)value { return value != nil; }
- (id)init { return [self initWithScene:nil workspace:nil client:nil]; }
- (id)initWithScene:(id)value workspace:(id)workspaceValue client:(id)clientValue {
    if ((self = [super init])) {
        scene = value;
        workspace = workspaceValue;
        client = clientValue;
        hostingView = value == nil ? nil : [[NSSceneHostingView alloc] initWithScene:value];
        hostingView.controller = self;
        id identifier = nil;
        if ([value respondsToSelector:@selector(identifier)])
            identifier = ((id (*)(id, SEL))objc_msgSend)(value, @selector(identifier));
        if (![identifier isKindOfClass:[NSString class]]) identifier = @"";
        objc_setAssociatedObject(self, &PearsSceneHostingIdentifierKey, [identifier copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}
- (NSSceneHostingView *)hostingView { return hostingView; }
- (NSString *)sceneIdentifier { return objc_getAssociatedObject(self, &PearsSceneHostingIdentifierKey); }
- (id)scene { return scene; }
- (void)setScene:(id)value {
    if (scene == value) return;
    id oldScene = scene;
    if (hostingView) [hostingView sceneDidInvalidate:oldScene withContext:nil];
    scene = value;
    hostingView = value ? [[NSSceneHostingView alloc] initWithScene:value] : nil;
    hostingView.controller = self;
    id identifier = [value respondsToSelector:@selector(identifier)]
        ? ((id (*)(id, SEL))objc_msgSend)(value, @selector(identifier)) : nil;
    if (![identifier isKindOfClass:[NSString class]]) identifier = @"";
    objc_setAssociatedObject(self, &PearsSceneHostingIdentifierKey, [identifier copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (id)workspace { return workspace; }
- (id)client { return client; }
- (id)delegate { return objc_getAssociatedObject(self, &PearsSceneHostingDelegateKey); }
- (void)setDelegate:(id)value {
    objc_setAssociatedObject(self, &PearsSceneHostingDelegateKey, value, OBJC_ASSOCIATION_ASSIGN);
}
- (void)activate {
    if (scene == nil)
        return;
    if ([scene respondsToSelector:@selector(activate)])
        [scene performSelector:@selector(activate)];
    // TODO: Request a FrontBoard connection when its workspace service is available.
}
- (void)invalidate {
    id oldScene = scene;
    if (oldScene == nil && hostingView == nil) return;
    if (hostingView) [hostingView sceneDidInvalidate:oldScene withContext:nil];
    scene = nil;
    if ([oldScene isKindOfClass:[NSScene class]])
        [NSScene disconnectScene:oldScene];
    else if ([oldScene respondsToSelector:@selector(invalidate)])
        [oldScene performSelector:@selector(invalidate)];
    hostingView = nil;
}
@end
