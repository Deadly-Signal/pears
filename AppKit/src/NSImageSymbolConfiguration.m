// SPDX-License-Identifier: MIT
#import <AppKit/NSImageSymbolConfiguration.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <math.h>
#import <objc/runtime.h>

// Values not represented in Tahoe's measured ivar layout live in an associated
// dictionary so the public object layout remains ABI-compatible.
static char PearsSymbolExtrasKey;

// TODO: Pass stored fields to glyph resolution once a symbol-font renderer
// exists; this class currently owns validated and codable configuration state.
static NSDictionary *symbol_extras(NSImageSymbolConfiguration *object)
{
    return objc_getAssociatedObject(object, &PearsSymbolExtrasKey);
}

static NSImageSymbolConfiguration *symbol_make(double size, double weight,
                                                long long scale, NSArray *colors,
                                                long long style, signed char multi,
                                                long long mode, long long colorMode,
                                                double value)
{
    NSImageSymbolConfiguration *result = [[NSImageSymbolConfiguration alloc] init];
    result->_pointSize = isfinite(size) && size >= 0.0 ? size : 0.0;
    result->_weight = isfinite(weight) ? fmax(-1.0, fmin(1.0, weight)) : 0.0;
    result->_scale = scale >= 0 && scale <= 3 ? scale : 0;
    result->_renderingStyle = style;
    result->_colors = [colors copy];
    result->_prefersMulticolor = multi != 0;
    result->_variableValueMode = mode >= 0 && mode <= 2 ? mode : 0;
    result->_colorRenderingMode = colorMode;
    objc_setAssociatedObject(result, &PearsSymbolExtrasKey,
        @{@"variableValue": @(isfinite(value) ? fmax(0.0, fmin(1.0, value)) : 0.0)},
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return result;
}

@implementation NSImageSymbolConfiguration
+ (BOOL)supportsSecureCoding { return YES; }
+ (instancetype)configurationWithPointSize:(double)s weight:(double)w { return [self configurationWithPointSize:s weight:w scale:0]; }
+ (instancetype)configurationWithPointSize:(double)s weight:(double)w scale:(long long)scale { return symbol_make(s,w,scale,nil,0,0,0,0,0); }
+ (instancetype)configurationWithTextStyle:(NSString *)style
{
    return [self configurationWithTextStyle:style scale:0];
}
+ (instancetype)configurationWithTextStyle:(NSString *)style scale:(long long)scale
{
    static NSDictionary *sizes;
    if (sizes == nil) sizes = @{@"largeTitle":@34, @"title1":@28, @"title2":@22, @"title3":@20, @"headline":@17, @"body":@17, @"callout":@16, @"subheadline":@15, @"footnote":@13, @"caption1":@12, @"caption2":@11};
    NSNumber *size = [sizes objectForKey:style];
    return symbol_make(size == nil ? 0 : [size doubleValue],0,scale,nil,0,0,0,0,0);
}
+ (instancetype)configurationWithTextStyle:(NSString *)style scale:(long long)scale weight:(double)weight
{
    NSImageSymbolConfiguration *base = [self configurationWithTextStyle:style scale:scale];
    return symbol_make(base->_pointSize,weight,scale,nil,0,0,0,0,0);
}
+ (instancetype)configurationWithScale:(long long)scale { return symbol_make(0,0,scale,nil,0,0,0,0,0); }
+ (instancetype)configurationWithHierarchicalColor:(NSColor *)color { return symbol_make(0,0,0,color == nil ? nil : @[color],1,0,0,0,0); }
+ (instancetype)configurationWithHierarchicalColors:(NSArray *)colors
{
    return symbol_make(0, 0, 0, colors, 1, 0, 0, 0, 0);
}
+ (instancetype)configurationWithPaletteColors:(NSArray *)colors { return symbol_make(0,0,0,colors,2,0,0,0,0); }
+ (instancetype)configurationWithColorRenderingMode:(long long)mode
{
    return symbol_make(0, 0, 0, nil, 0, 0, 0, mode, 0);
}
+ (instancetype)configurationPreferringColorRenderingMode:(long long)mode
{
    return [self configurationWithColorRenderingMode:mode];
}
+ (instancetype)configurationPreferringHierarchical
{
    return symbol_make(0, 0, 0, nil, 1, 0, 0, 0, 0);
}
+ (instancetype)configurationWithVariableValueMode:(long long)mode
{
    return symbol_make(0, 0, 0, nil, 0, 0, mode, 0, 0);
}
+ (instancetype)configurationWithUnspecifiedValues
{
    return symbol_make(0, 0, 0, nil, 0, 0, 0, 0, 0);
}
+ (instancetype)configurationWithVariableValue:(double)value { return [self configurationWithVariableValue:value variableValueMode:0]; }
+ (instancetype)configurationWithVariableValue:(double)value variableValueMode:(long long)mode { return symbol_make(0,0,0,nil,0,0,mode,0,value); }
+ (instancetype)configurationWithPointSize:(double)s weight:(double)w scale:(long long)scale variableValue:(double)value variableValueMode:(long long)mode { return symbol_make(s,w,scale,nil,0,0,mode,0,value); }
+ (instancetype)configurationPreferringContrast { return symbol_make(0,0,0,nil,0,0,0,1,0); }
+ (instancetype)configurationPreferringMonochrome { return symbol_make(0,0,0,nil,0,0,0,0,0); }
+ (instancetype)configurationPreferringMulticolor { return symbol_make(0,0,0,nil,0,1,0,0,0); }
- (double)pointSize { return _pointSize; }
- (double)weight { return _weight; }
- (long long)scale { return _scale; }
- (long long)renderingStyle { return _renderingStyle; }
- (NSArray *)colors { return _colors; }
- (signed char)prefersMulticolor { return _prefersMulticolor; }
- (long long)variableValueMode { return _variableValueMode; }
- (long long)colorRenderingMode { return _colorRenderingMode; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; return self; }
- (instancetype)configurationByApplyingConfiguration:(NSImageSymbolConfiguration *)other
{
    if (other == nil) return self;
    NSDictionary *extras = symbol_extras(other);
    return symbol_make(other->_pointSize ?: _pointSize, other->_weight ?: _weight,
        other->_scale ?: _scale, other->_colors ?: _colors,
        other->_renderingStyle ?: _renderingStyle,
        other->_prefersMulticolor ?: _prefersMulticolor,
        other->_variableValueMode ?: _variableValueMode,
        other->_colorRenderingMode ?: _colorRenderingMode,
        [[extras objectForKey:@"variableValue"] doubleValue]);
}
- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeDouble:_pointSize forKey:@"pointSize"];
    [coder encodeDouble:_weight forKey:@"weight"];
    [coder encodeInteger:_scale forKey:@"scale"];
    [coder encodeInteger:_renderingStyle forKey:@"renderingStyle"];
    [coder encodeObject:_colors forKey:@"colors"];
    [coder encodeBool:_prefersMulticolor forKey:@"prefersMulticolor"];
    [coder encodeInteger:_variableValueMode forKey:@"variableValueMode"];
    [coder encodeInteger:_colorRenderingMode forKey:@"colorRenderingMode"];
    [coder encodeDouble:[[symbol_extras(self) objectForKey:@"variableValue"] doubleValue] forKey:@"variableValue"];
}
- (instancetype)initWithCoder:(NSCoder *)coder
{
    NSArray *colors = [coder decodeObjectOfClass:[NSArray class] forKey:@"colors"];
    self = [super init];
    if (self == nil) return nil;
    _pointSize = [coder decodeDoubleForKey:@"pointSize"];
    _weight = [coder decodeDoubleForKey:@"weight"];
    _scale = [coder decodeIntegerForKey:@"scale"];
    _renderingStyle = [coder decodeIntegerForKey:@"renderingStyle"];
    _colors = [colors copy];
    _prefersMulticolor = [coder decodeBoolForKey:@"prefersMulticolor"];
    _variableValueMode = [coder decodeIntegerForKey:@"variableValueMode"];
    _colorRenderingMode = [coder decodeIntegerForKey:@"colorRenderingMode"];
    objc_setAssociatedObject(self, &PearsSymbolExtrasKey,
        @{@"variableValue": @([coder decodeDoubleForKey:@"variableValue"])},
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (!isfinite(_pointSize) || _pointSize < 0.0) _pointSize = 0.0;
    if (!isfinite(_weight)) _weight = 0.0;
    if (_scale < 0 || _scale > 3) _scale = 0;
    if (_variableValueMode < 0 || _variableValueMode > 2) _variableValueMode = 0;
    return self;
}
- (BOOL)isEqual:(id)object
{
    if (object == self) return YES;
    if (![object isKindOfClass:[NSImageSymbolConfiguration class]]) return NO;
    NSImageSymbolConfiguration *other = object;
    return _pointSize == other->_pointSize && _weight == other->_weight &&
        _scale == other->_scale && _renderingStyle == other->_renderingStyle &&
        _prefersMulticolor == other->_prefersMulticolor &&
        _variableValueMode == other->_variableValueMode &&
        _colorRenderingMode == other->_colorRenderingMode &&
        ((_colors == other->_colors) || [_colors isEqual:other->_colors]) &&
        [[symbol_extras(self) objectForKey:@"variableValue"] isEqual:
         [symbol_extras(other) objectForKey:@"variableValue"]];
}
- (NSUInteger)hash
{
    NSUInteger result = [_colors hash];
    result = result * 31u + (NSUInteger)(_pointSize * 1000.0);
    result = result * 31u + (NSUInteger)((_weight + 1.0) * 1000.0);
    result = result * 31u + (NSUInteger)_scale;
    result = result * 31u + (NSUInteger)_renderingStyle;
    result = result * 31u + (NSUInteger)(_prefersMulticolor != 0);
    result = result * 31u + (NSUInteger)_variableValueMode;
    result = result * 31u + (NSUInteger)_colorRenderingMode;
    result = result * 31u + [[symbol_extras(self) objectForKey:@"variableValue"] hash];
    return result;
}
- (NSString *)description
{
    return [NSString stringWithFormat:@"<%@: %p; pointSize=%.3f, weight=%.3f, scale=%lld, colors=%@, variableValueMode=%lld>",
        NSStringFromClass([self class]), self, _pointSize, _weight, _scale, _colors, _variableValueMode];
}
@end
