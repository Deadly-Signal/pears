// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@interface NSViewLayoutRegion : NSObject {
@private long long _area;
@private long long _axis;
}
+ (instancetype)marginsLayoutRegionWithCornerAdaptation:(long long)adaptation;
+ (instancetype)safeAreaLayoutRegionWithCornerAdaptation:(long long)adaptation;
@property (readonly, nonatomic) long long _area;
@property (readonly, nonatomic) long long _adaptivityAxis;
- (instancetype)initWithArea:(long long)area withAdaptivityAxis:(long long)axis;
@end
