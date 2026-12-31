// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionLayoutSpacing.h>
#import <math.h>
@implementation _NSCollectionLayoutSpacing
+ (instancetype)defaultSpacing { return [self flexibleSpacing:0.0]; }
+ (instancetype)fixedSpacing:(double)value { return [[self alloc] initWithSpacing:value flexible:0]; }
+ (instancetype)flexibleSpacing:(double)value { return [[self alloc] initWithSpacing:value flexible:1]; }
- (instancetype)initWithSpacing:(double)value flexible:(signed char)flexible { self=[super init]; if(self){_spacing=isfinite(value)?value:0.0;_isFlexible=flexible!=0;} return self; }
- (double)spacing { return _spacing; }
- (signed char)isFlexibleSpacing { return _isFlexible; }
- (signed char)isFixedSpacing { return !_isFlexible; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; return self; }
- (id)_apiRepresentation { return self; }
- (BOOL)isEqual:(id)object { return object==self || ([object isKindOfClass:[_NSCollectionLayoutSpacing class]] && _spacing==[object spacing] && _isFlexible==[object isFlexibleSpacing]); }
- (NSUInteger)hash { return (NSUInteger)(_spacing*2654435761.0) ^ (NSUInteger)_isFlexible; }
@end
