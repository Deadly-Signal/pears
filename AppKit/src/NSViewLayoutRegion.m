// SPDX-License-Identifier: MIT
#import <AppKit/NSViewLayoutRegion.h>
@implementation NSViewLayoutRegion
+ (instancetype)marginsLayoutRegionWithCornerAdaptation:(long long)value { return [[self alloc] initWithArea:1 withAdaptivityAxis:value]; }
+ (instancetype)safeAreaLayoutRegionWithCornerAdaptation:(long long)value { return [[self alloc] initWithArea:0 withAdaptivityAxis:value]; }
- (instancetype)initWithArea:(long long)area withAdaptivityAxis:(long long)axis { if ((self = [super init])) { _area = area; _axis = axis; } return self; }
- (long long)_area { return _area; }
- (long long)_adaptivityAxis { return _axis; }
@end
