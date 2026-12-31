// SPDX-License-Identifier: MIT
#import <AppKit/NSSceneConfiguration.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

@implementation NSSceneConfiguration
+ (BOOL)supportsSecureCoding { return YES; }
- (id)init {
    if ((self = [super init])) {
        delegateClass = Nil;
        sceneClass = Nil;
    }
    return self;
}
- (Class)delegateClass { return delegateClass; }
- (void)setDelegateClass:(Class)value { delegateClass = value; }
- (Class)sceneClass { return sceneClass; }
- (void)setSceneClass:(Class)value { sceneClass = value; }
- (id)copyWithZone:(NSZone *)zone {
    (void)zone;
    NSSceneConfiguration *copy = [[[self class] alloc] init];
    copy.delegateClass = delegateClass;
    copy.sceneClass = sceneClass;
    return copy;
}
- (void)encodeWithCoder:(NSCoder *)coder {
    [coder encodeObject:delegateClass == Nil ? nil : NSStringFromClass(delegateClass) forKey:@"delegateClass"];
    [coder encodeObject:sceneClass == Nil ? nil : NSStringFromClass(sceneClass) forKey:@"sceneClass"];
}
- (id)initWithCoder:(NSCoder *)coder {
    if ((self = [self init])) {
        NSString *name = [coder decodeObjectForKey:@"delegateClass"];
        delegateClass = name == nil ? Nil : NSClassFromString(name);
        name = [coder decodeObjectForKey:@"sceneClass"];
        sceneClass = name == nil ? Nil : NSClassFromString(name);
    }
    return self;
}
@end
