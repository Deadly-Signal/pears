// SPDX-License-Identifier: MIT
#import <AppKit/NSSceneHostingController.h>
#import <AppKit/NSScene.h>
#import <AppKit/NSSceneHostingView.h>
#import <Foundation/NSString.h>
#import <objc/message.h>
#import <objc/runtime.h>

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
    scene = value;
    if (value != nil && hostingView == nil) {
        hostingView = [[NSSceneHostingView alloc] initWithScene:value];
        hostingView.controller = self;
    }
}
- (id)workspace { return workspace; }
- (id)client { return client; }
- (id)delegate { return objc_getAssociatedObject(self, &PearsSceneHostingDelegateKey); }
- (void)setDelegate:(id)value {
    objc_setAssociatedObject(self, &PearsSceneHostingDelegateKey, value, OBJC_ASSOCIATION_ASSIGN);
}
- (void)activate {
    // TODO: Connect and activate through FrontBoard when the service is available.
}
- (void)invalidate {
    if ([scene respondsToSelector:@selector(invalidate)]) [scene invalidate];
    scene = nil;
    hostingView = nil;
}
@end
