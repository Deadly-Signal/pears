// SPDX-License-Identifier: MIT
#import <AppKit/NSApplicationSceneWorkspace.h>
#import <AppKit/NSScene.h>
#import <Foundation/NSArray.h>
#import <objc/message.h>
#import <Foundation/NSMutableDictionary.h>
#import <objc/runtime.h>

static char PearsApplicationSceneWorkspaceSharedKey;
static char PearsApplicationSceneWorkspaceSceneMapKey;

@implementation NSApplicationSceneWorkspace
+ (id)shared {
    NSApplicationSceneWorkspace *workspace = objc_getAssociatedObject(self, &PearsApplicationSceneWorkspaceSharedKey);
    if (workspace == nil) {
        workspace = [[self alloc] init];
        objc_setAssociatedObject(self, &PearsApplicationSceneWorkspaceSharedKey, workspace, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return workspace;
}
- (id)init {
    if ((self = [super init])) {
        (void)sceneHandlers;
    }
    return self;
}
- (id)workspace { return (__bridge id)underlyingWorkspace; }
- (id)appkitHandler { return appkitHandler; }
- (void)setAppkitHandler:(id)value { appkitHandler = value; }
- (id)uikitHandler { return uikitHandler; }
- (void)setUikitHandler:(id)value { uikitHandler = value; }
- (id)callOutQueue { return callOutQueue; }
- (void)setCallOutQueue:(id)value { callOutQueue = value; }
- (NSMutableDictionary *)_sceneMap {
    NSMutableDictionary *map = objc_getAssociatedObject(self, &PearsApplicationSceneWorkspaceSceneMapKey);
    if (map == nil) {
        map = [[NSMutableDictionary alloc] init];
        objc_setAssociatedObject(self, &PearsApplicationSceneWorkspaceSceneMapKey, map, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return map;
}
- (void)workspace:(id)value didCreateScene:(id)scene withTransitionContext:(id)context completion:(id)completion {
    (void)value;
    (void)context;
    if (scene != nil) {
        id identifier = [scene respondsToSelector:@selector(identifier)]
            ? ((id (*)(id, SEL))objc_msgSend)(scene, @selector(identifier)) : nil;
        if (identifier != nil) [[self _sceneMap] setObject:scene forKey:identifier];
    }
    if (completion != nil) ((void (^)(void))completion)();
}
- (void)workspace:(id)value didReceiveActions:(id)actions {
    (void)value;
    id handler = (id)appkitHandler;
    if ([handler respondsToSelector:@selector(workspace:didReceiveActions:)])
        [handler workspace:self didReceiveActions:actions];
}
- (void)workspace:(id)value willDestroyScene:(id)scene withTransitionContext:(id)context completion:(id)completion {
    (void)value;
    (void)context;
    id identifier = [scene respondsToSelector:@selector(identifier)]
        ? ((id (*)(id, SEL))objc_msgSend)(scene, @selector(identifier)) : nil;
    if (identifier != nil) [[self _sceneMap] removeObjectForKey:identifier];
    if (completion != nil) ((void (^)(void))completion)();
}
@end
