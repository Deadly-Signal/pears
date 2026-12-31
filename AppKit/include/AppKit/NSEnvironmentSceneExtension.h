// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
// FrontBoardServices is a runtime dependency but its private SDK headers are
// not part of this clean-room SDK surface.
// TODO: Inherit from FBSSceneExtension when the private framework is linked.
@interface NSEnvironmentSceneExtension : NSObject
+ (signed char)propagateToSceneWithDefinition:(id)definition;
+ (id)clientComponents;
+ (id)clientSettingsExtensions;
+ (id)hostComponents;
+ (id)settingsExtensions;
@end
