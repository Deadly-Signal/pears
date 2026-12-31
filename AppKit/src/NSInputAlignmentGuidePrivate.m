// SPDX-License-Identifier: MIT
#import <AppKit/NSInputAlignmentGuidePrivate.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSValue.h>

@implementation _NSInputAlignmentGuide
- (NSArray *)referenceValues { return _referenceValues ?: @[]; }
- (NSPoint)pointValueAtIndex:(NSUInteger)index
{
    id value = index < _referenceValues.count ? _referenceValues[index] : nil;
    if ([value respondsToSelector:@selector(pointValue)])
        return [value pointValue];
    if ([value respondsToSelector:@selector(doubleValue)])
        return NSMakePoint([value doubleValue], 0.0);
    return NSZeroPoint;
}
- (double)xDoubleValueAtIndex:(NSUInteger)index { return [self pointValueAtIndex:index].x; }
- (double)yDoubleValueAtIndex:(NSUInteger)index { return [self pointValueAtIndex:index].y; }
- (BOOL)isEqual:(id)object
{
    if (object == self) return YES;
    if (![object isKindOfClass:[_NSInputAlignmentGuide class]]) return NO;
    _NSInputAlignmentGuide *other = object;
    return _guideType == other->_guideType &&
           _representativeIndex == other->_representativeIndex &&
           [self.referenceValues isEqual:other.referenceValues];
}
@end
