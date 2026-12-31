// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@class NSDictionary;
@interface NSSceneConnectionOptions : NSObject {
@private
    id _FBSScene;
}
@property (nonatomic, retain) id _FBSScene;
@property (nonatomic, copy) NSDictionary *requestParameters;
- (id)initWithFBSScene:(id)scene specification:(id)specification;
@end

