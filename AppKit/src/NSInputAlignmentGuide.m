// SPDX-License-Identifier: MIT
#import <AppKit/NSInputAlignmentGuide.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>

@implementation NSInputAlignmentGuide
+ (instancetype)guideWithType:(long long)type referenceValues:(NSArray *)values
{
    return [[self alloc] initWithType:type referenceValues:values];
}
+ (NSArray<NSInputAlignmentGuide *> *)guidesBorderingRect:(NSRect)rect
{
    NSArray *left = @[@(NSMinX(rect))];
    NSArray *right = @[@(NSMaxX(rect))];
    NSArray *bottom = @[@(NSMinY(rect))];
    NSArray *top = @[@(NSMaxY(rect))];
    return @[[self guideWithType:0 referenceValues:left],
             [self guideWithType:0 referenceValues:right],
             [self guideWithType:1 referenceValues:bottom],
             [self guideWithType:1 referenceValues:top]];
}
- (instancetype)initWithType:(long long)type referenceValues:(NSArray *)values
{
    self = [super init];
    if (self) {
        _guideType = type;
        _referenceValues = [values copy] ?: @[];
    }
    return self;
}
- (long long)guideType { return _guideType; }
- (NSArray *)referenceValues { return _referenceValues; }
- (BOOL)isEqual:(id)object
{
    if (object == self)
        return YES;
    if (![object isKindOfClass:[NSInputAlignmentGuide class]])
        return NO;
    NSInputAlignmentGuide *other = object;
    return _guideType == other->_guideType
        && [_referenceValues isEqual:other->_referenceValues];
}
- (NSUInteger)hash { return (NSUInteger)_guideType ^ _referenceValues.hash; }
@end
