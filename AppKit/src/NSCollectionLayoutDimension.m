// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionLayoutDimension.h>
#import <Foundation/NSString.h>
#import <math.h>

enum { NSLayoutDimensionAbsolute = 0, NSLayoutDimensionFractionalWidth = 1,
       NSLayoutDimensionFractionalHeight = 2, NSLayoutDimensionEstimated = 3 };

@implementation _NSCollectionLayoutDimension
+ (instancetype)absolute:(double)value { return [[self alloc] initWithSemantic:NSLayoutDimensionAbsolute dimension:value]; }
+ (instancetype)estimated:(double)value { return [[self alloc] initWithSemantic:NSLayoutDimensionEstimated dimension:value]; }
+ (instancetype)fractionalWidth:(double)value { return [[self alloc] initWithSemantic:NSLayoutDimensionFractionalWidth dimension:value]; }
+ (instancetype)fractionalHeight:(double)value { return [[self alloc] initWithSemantic:NSLayoutDimensionFractionalHeight dimension:value]; }
- (instancetype)initWithSemantic:(long long)semantic dimension:(double)value
{
    self = [super init];
    if (self != nil) { _semantic = semantic; _dimension = isfinite(value) ? value : 0.0; }
    return self;
}
- (double)dimension { return _dimension; }
- (signed char)isAbsolute { return _semantic == NSLayoutDimensionAbsolute; }
- (signed char)isEstimated { return _semantic == NSLayoutDimensionEstimated; }
- (signed char)isFractionalWidth { return _semantic == NSLayoutDimensionFractionalWidth; }
- (signed char)isFractionalHeight { return _semantic == NSLayoutDimensionFractionalHeight; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; return self; }
- (id)_apiRepresentation { return self; }
- (BOOL)isEqual:(id)object
{
    if (object == self) return YES;
    if (![object isKindOfClass:[_NSCollectionLayoutDimension class]]) return NO;
    _NSCollectionLayoutDimension *other = object;
    return _semantic == other->_semantic && _dimension == other->_dimension;
}
- (NSUInteger)hash { return (NSUInteger)_semantic ^ (NSUInteger)(_dimension * 2654435761.0); }
- (NSString *)description { return [NSString stringWithFormat:@"<%@: %lld %.6g>", NSStringFromClass([self class]), _semantic, _dimension]; }
@end
