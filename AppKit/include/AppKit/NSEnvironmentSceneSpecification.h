// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
// FrontBoardServices is a runtime dependency but its private SDK headers are
// not part of this clean-room SDK surface.
// TODO: Inherit from FBSSceneSpecification when the private framework is linked.
@interface NSEnvironmentSceneSpecification : NSObject
@property (nonatomic, readonly) signed char isAppKitSubclass;
@property (nonatomic, readonly) NSArray *defaultExtensions;
@end
