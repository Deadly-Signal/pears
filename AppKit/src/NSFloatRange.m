// SPDX-License-Identifier: MIT
#import <AppKit/NSFloatRange.h>
#import <Foundation/NSCoder.h>
#import <math.h>
@implementation NSFloatRange
+ (BOOL)supportsSecureCoding { return YES; }
+ (instancetype)rangeWithLocation:(double)location length:(double)length { return [[self alloc] initWithLocation:location length:length]; }
- (instancetype)initWithLocation:(double)location length:(double)length {
    if ((self=[super init])) { _location=location; _length=length; } return self;
}
- (double)location { return _location; }
- (double)length { return _length; }
- (BOOL)isEqualToRange:(NSFloatRange *)range { return range && _location==range.location && _length==range.length; }
- (BOOL)isEqual:(id)object { return object==self || ([object isKindOfClass:[NSFloatRange class]] && [self isEqualToRange:object]); }
- (NSUInteger)hash { return (NSUInteger)(_location*31.0 + _length); }
- (id)copyWithZone:(NSZone *)zone { (void)zone; return self; }
- (NSRange)rangeValue {
    if (!isfinite(_location) || !isfinite(_length) || _location<0 || _length<0 ||
        _location>(double)NSUIntegerMax || _length>(double)NSUIntegerMax) return NSMakeRange(NSNotFound,0);
    return NSMakeRange((NSUInteger)_location,(NSUInteger)_length);
}
- (NSFloatRange *)intersectionWithRange:(NSFloatRange *)range {
    double start=fmax(_location,range.location), end=fmin(_location+_length,range.location+range.length);
    return [NSFloatRange rangeWithLocation:start length:fmax(0.0,end-start)];
}
- (void)encodeWithCoder:(NSCoder *)coder { [coder encodeDouble:_location forKey:@"location"]; [coder encodeDouble:_length forKey:@"length"]; }
- (instancetype)initWithCoder:(NSCoder *)coder { return [self initWithLocation:[coder decodeDoubleForKey:@"location"] length:[coder decodeDoubleForKey:@"length"]]; }
@end
