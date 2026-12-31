// SPDX-License-Identifier: MIT
#import <AppKit/NSSceneConnectionOptions.h>
#import <Foundation/NSDictionary.h>
#import <objc/runtime.h>

static char PearsSceneConnectionRequestParametersKey;

@implementation NSSceneConnectionOptions
- (id)init {
    return [self initWithFBSScene:nil specification:nil];
}
- (id)initWithFBSScene:(id)scene specification:(id)specification {
    (void)specification;
    if ((self = [super init])) _FBSScene = scene;
    return self;
}
- (id)_FBSScene { return _FBSScene; }
- (void)set_FBSScene:(id)scene { _FBSScene = scene; }
- (NSDictionary *)requestParameters {
    return objc_getAssociatedObject(self, &PearsSceneConnectionRequestParametersKey);
}
- (void)setRequestParameters:(NSDictionary *)value {
    objc_setAssociatedObject(self, &PearsSceneConnectionRequestParametersKey, [value copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
@end
