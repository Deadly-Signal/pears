// SPDX-License-Identifier: MIT
#import <AppKit/NSSceneSession.h>
#import <AppKit/NSSceneConfiguration.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSString.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSUUID.h>
#import <objc/runtime.h>

static char PearsSceneSessionInfoKey;
extern char PearsSceneSessionSceneAssociationKey;
static char PearsSceneSessionConfigurationKey;

@implementation NSSceneSession
+ (BOOL)supportsSecureCoding { return YES; }
- (id)init {
    return [self initWithPersistentIdentifier:[[NSUUID UUID] UUIDString]];
}
- (id)initWithPersistentIdentifier:(NSString *)identifier {
    if ((self = [super init])) {
        underlyingPersistentIdentifier = [identifier copy] ?: [[NSUUID UUID] UUIDString];
    }
    return self;
}
- (NSString *)persistentIdentifier { return underlyingPersistentIdentifier; }
- (id)scene { return objc_getAssociatedObject(self, &PearsSceneSessionSceneAssociationKey); }
- (NSSceneConfiguration *)configuration {
    NSSceneConfiguration *value = objc_getAssociatedObject(self, &PearsSceneSessionConfigurationKey);
    if (value == nil) {
        value = [[NSSceneConfiguration alloc] init];
        objc_setAssociatedObject(self, &PearsSceneSessionConfigurationKey, value, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return value;
}
- (NSDictionary *)userInfo { return objc_getAssociatedObject(self, &PearsSceneSessionInfoKey); }
- (void)setUserInfo:(NSDictionary *)info {
    objc_setAssociatedObject(self, &PearsSceneSessionInfoKey, [info copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)encodeWithCoder:(NSCoder *)coder {
    [coder encodeObject:self.persistentIdentifier forKey:@"persistentIdentifier"];
    [coder encodeObject:self.userInfo forKey:@"userInfo"];
    [coder encodeObject:self.configuration forKey:@"configuration"];
}
- (id)initWithCoder:(NSCoder *)coder {
    if ((self = [self initWithPersistentIdentifier:[coder decodeObjectForKey:@"persistentIdentifier"]])) {
        self.userInfo = [coder decodeObjectForKey:@"userInfo"];
        NSSceneConfiguration *configuration = [coder decodeObjectForKey:@"configuration"];
        if (configuration != nil)
            objc_setAssociatedObject(self, &PearsSceneSessionConfigurationKey, configuration, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}
@end
