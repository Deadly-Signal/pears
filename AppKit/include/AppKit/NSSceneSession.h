// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@class NSScene, NSSceneConfiguration, NSString, NSDictionary;

@interface NSSceneSession : NSObject <NSSecureCoding, NSCoding> {
@private
    id underlyingPersistentIdentifier;
    id underlyingScene;
    id underlyingConfiguration;
    void *userInfo;
}
@property (nonatomic, readonly) NSString *persistentIdentifier;
@property (nonatomic, readonly) NSScene *scene;
@property (nonatomic, readonly) NSSceneConfiguration *configuration;
@property (nonatomic, copy) NSDictionary *userInfo;
- (id)initWithPersistentIdentifier:(NSString *)identifier;
@end

