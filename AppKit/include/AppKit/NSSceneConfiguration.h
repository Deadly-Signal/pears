// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@interface NSSceneConfiguration : NSObject <NSCopying, NSSecureCoding, NSCoding> {
@private
    Class delegateClass;
    Class sceneClass;
}
@property (nonatomic) Class delegateClass;
@property (nonatomic) Class sceneClass;
@end

