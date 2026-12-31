// SPDX-License-Identifier: MIT
#import <AppKit/NSScene.h>
#import <AppKit/NSSceneSession.h>
#import <AppKit/NSSceneConnectionOptions.h>
#import <Foundation/NSString.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSDictionary.h>
#import <objc/runtime.h>

char PearsSceneSessionSceneAssociationKey;
static char PearsSceneTitleKey;
static char PearsSceneRoleKey;
static char PearsSceneStateKey;
static char PearsSceneRequestParametersKey;
static char PearsActiveScenesKey;

@implementation NSScene
- (id)init { return [self initWithSession:nil connectionOptions:nil]; }
- (id)initWithSession:(NSSceneSession *)value connectionOptions:(NSSceneConnectionOptions *)options {
    if ((self = [super init])) {
        session = value;
        underlyingFBSScene = options._FBSScene;
        invalidated = NO;
        self.requestParameters = options.requestParameters;
        self.state = @"connected";
        if (value != nil)
            objc_setAssociatedObject(value, &PearsSceneSessionSceneAssociationKey, self, OBJC_ASSOCIATION_ASSIGN);
        if (underlyingFBSScene != nil)
            objc_setAssociatedObject(underlyingFBSScene, &PearsSceneSessionSceneAssociationKey, self, OBJC_ASSOCIATION_ASSIGN);
        @synchronized ([NSScene class]) {
            NSMutableArray *active = objc_getAssociatedObject([NSScene class], &PearsActiveScenesKey);
            if (active == nil) {
                active = [[NSMutableArray alloc] init];
                objc_setAssociatedObject([NSScene class], &PearsActiveScenesKey, active, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
            if (![active containsObject:self])
                [active addObject:self];
        }
    }
    return self;
}
- (NSSceneSession *)session { return session; }
- (id)delegate { return delegate; }
- (void)setDelegate:(id)value { delegate = value; }
- (id)_FBSScene { return underlyingFBSScene; }
+ (id)_sceneForFBSScene:(id)fbScene {
    if (fbScene == nil) return nil;
    return objc_getAssociatedObject(fbScene, &PearsSceneSessionSceneAssociationKey);
}
- (NSString *)title { return objc_getAssociatedObject(self, &PearsSceneTitleKey); }
- (void)setTitle:(NSString *)value {
    objc_setAssociatedObject(self, &PearsSceneTitleKey, [value copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSString *)role { return objc_getAssociatedObject(self, &PearsSceneRoleKey); }
- (void)setRole:(NSString *)value {
    objc_setAssociatedObject(self, &PearsSceneRoleKey, [value copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSString *)state { return objc_getAssociatedObject(self, &PearsSceneStateKey); }
- (void)setState:(NSString *)value {
    objc_setAssociatedObject(self, &PearsSceneStateKey, [value copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSDictionary *)requestParameters { return objc_getAssociatedObject(self, &PearsSceneRequestParametersKey); }
- (void)setRequestParameters:(NSDictionary *)value {
    objc_setAssociatedObject(self, &PearsSceneRequestParametersKey, [value copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
+ (NSArray *)activeScenes {
    @synchronized ([NSScene class]) {
        NSArray *scenes = objc_getAssociatedObject([NSScene class], &PearsActiveScenesKey);
        return scenes ? [scenes copy] : @[];
    }
}
+ (void)requestSceneWithParameters:(NSDictionary *)parameters {
    // The request is intentionally not materialized as a fake active scene.
    (void)parameters;
    // TODO: Submit this request through FrontBoard once a workspace service exists.
}
+ (void)disconnectScene:(NSScene *)value {
    if (value == nil || value->invalidated)
        return;
    value->invalidated = YES;
    value.state = @"disconnected";
    @synchronized ([NSScene class]) {
        NSMutableArray *active = objc_getAssociatedObject([NSScene class], &PearsActiveScenesKey);
        [active removeObjectIdenticalTo:value];
    }
    if (value.session != nil &&
        objc_getAssociatedObject(value.session, &PearsSceneSessionSceneAssociationKey) == value)
        objc_setAssociatedObject(value.session, &PearsSceneSessionSceneAssociationKey, nil, OBJC_ASSOCIATION_ASSIGN);
    if (value._FBSScene != nil &&
        objc_getAssociatedObject(value._FBSScene, &PearsSceneSessionSceneAssociationKey) == value)
        objc_setAssociatedObject(value._FBSScene, &PearsSceneSessionSceneAssociationKey, nil, OBJC_ASSOCIATION_ASSIGN);
    // TODO: Forward teardown to FrontBoard once a workspace service exists.
}
@end
