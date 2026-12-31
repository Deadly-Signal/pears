// SPDX-License-Identifier: MIT
#import <AppKit/NSImageSymbolConfiguration.h>
#import <AppKit/NSFont.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <math.h>
#import <objc/runtime.h>

static char PearsSymbolExtrasKey;

// TODO: Route validated state into the symbol renderer when that subsystem exists.
static NSDictionary *symbol_extras(NSImageSymbolConfiguration *object)
{
    return objc_getAssociatedObject(object, &PearsSymbolExtrasKey);
}

static double finite_clamp(double value, double low, double high, double fallback)
{
    return isfinite(value) ? fmax(low, fmin(high, value)) : fallback;
}

static NSArray *validated_colors(NSArray *colors)
{
    if (![colors isKindOfClass:[NSArray class]] || [colors count] > 16) return nil;
    for (id color in colors) if (![color isKindOfClass:[NSColor class]]) return nil;
    return [colors copy];
}

static NSImageSymbolConfiguration *symbol_make(double size, double weight, long long scale,
    NSArray *colors, long long style, signed char multi, long long mode, long long colorMode,
    double value)
{
    NSImageSymbolConfiguration *result = [[NSImageSymbolConfiguration alloc] initWithPointSize:size weight:weight scale:scale
        colors:colors renderingStyle:style preferringMulticolor:multi
        variableValueMode:mode colorRenderingMode:colorMode];
    objc_setAssociatedObject(result, &PearsSymbolExtrasKey,
        @{@"variableValue": @(finite_clamp(value, 0, 1, 0))}, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return result;
}

@implementation NSImageSymbolConfiguration
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)init
{
    return [self initWithPointSize:0 weight:0 scale:0 colors:nil renderingStyle:0
        preferringMulticolor:0 variableValueMode:0 colorRenderingMode:0];
}
- (instancetype)initWithPointSize:(double)size weight:(double)weight scale:(long long)scale
    colors:(NSArray *)colors renderingStyle:(long long)style preferringMulticolor:(signed char)multi
    variableValueMode:(long long)mode colorRenderingMode:(long long)colorMode
{
    if ((self = [super init])) {
        _pointSize = finite_clamp(size, 0, 10000, 0);
        _weight = finite_clamp(weight, -1, 1, 0);
        _scale = scale >= 0 && scale <= 3 ? scale : 0;
        _renderingStyle = style >= 0 && style <= 2 ? style : 0;
        _colors = validated_colors(colors);
        _prefersMulticolor = multi != 0;
        _variableValueMode = mode >= 0 && mode <= 2 ? mode : 0;
        _colorRenderingMode = colorMode >= 0 && colorMode <= 2 ? colorMode : 0;
        objc_setAssociatedObject(self, &PearsSymbolExtrasKey, @{@"variableValue": @0.0},
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}
+ (instancetype)configurationWithPointSize:(double)s weight:(double)w { return [self configurationWithPointSize:s weight:w scale:0]; }
+ (instancetype)configurationWithPointSize:(double)s weight:(double)w scale:(long long)scale { return symbol_make(s,w,scale,nil,0,0,0,0,0); }
+ (instancetype)configurationWithTextStyle:(NSString *)style { return [self configurationWithTextStyle:style scale:0]; }
+ (instancetype)configurationWithTextStyle:(NSString *)style scale:(long long)scale
{
    static NSDictionary *sizes;
    static NSDictionary *weights;
    if (sizes == nil) {
        sizes = @{@"largeTitle":@34, @"title1":@28, @"title2":@22, @"title3":@20,
            @"headline":@17, @"body":@17, @"callout":@16, @"subheadline":@15,
            @"footnote":@13, @"caption1":@12, @"caption2":@11};
        weights = @{@"headline":@0.4};
    }
    return symbol_make([[sizes objectForKey:style] doubleValue], [[weights objectForKey:style] doubleValue],
        scale, nil, 0, 0, 0, 0, 0);
}
+ (instancetype)configurationWithTextStyle:(NSString *)style scale:(long long)scale weight:(double)weight
{
    NSImageSymbolConfiguration *base = [self configurationWithTextStyle:style scale:scale];
    return symbol_make(base->_pointSize, finite_clamp(base->_weight + weight, -1, 1, base->_weight),
        scale, nil, 0, 0, 0, 0, 0);
}
+ (instancetype)configurationWithScale:(long long)scale { return symbol_make(0,0,scale,nil,0,0,0,0,0); }
+ (instancetype)configurationWithHierarchicalColor:(NSColor *)color { return [self _configurationWithHierarchicalColor:color]; }
+ (instancetype)_configurationWithHierarchicalColor:(NSColor *)color { return symbol_make(0,0,0,color ? @[color] : nil,1,0,0,0,0); }
+ (instancetype)_configurationWithDefaultHierarchicalColors { return symbol_make(0,0,0,nil,1,0,0,0,0); }
+ (instancetype)configurationWithHierarchicalColors:(NSArray *)colors { return symbol_make(0,0,0,colors,1,0,0,0,0); }
+ (instancetype)configurationWithPaletteColors:(NSArray *)colors { return symbol_make(0,0,0,colors,2,0,0,0,0); }
+ (instancetype)configurationWithColorRenderingMode:(long long)mode { return symbol_make(0,0,0,nil,0,0,0,mode,0); }
+ (instancetype)configurationPreferringColorRenderingMode:(long long)mode { return [self configurationWithColorRenderingMode:mode]; }
+ (instancetype)configurationPreferringHierarchical { return symbol_make(0,0,0,nil,1,0,0,0,0); }
+ (instancetype)configurationWithVariableValueMode:(long long)mode { return symbol_make(0,0,0,nil,0,0,mode,0,0); }
+ (instancetype)configurationWithUnspecifiedValues { return symbol_make(0,0,0,nil,0,0,0,0,0); }
+ (instancetype)configurationWithVariableValue:(double)value { return [self configurationWithVariableValue:value variableValueMode:0]; }
+ (instancetype)configurationWithVariableValue:(double)value variableValueMode:(long long)mode
{
    NSImageSymbolConfiguration *result = symbol_make(0,0,0,nil,0,0,mode,0,value);
    objc_setAssociatedObject(result, &PearsSymbolExtrasKey, @{@"variableValue": @(finite_clamp(value,0,1,0))}, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return result;
}
+ (instancetype)configurationWithPointSize:(double)s weight:(double)w scale:(long long)scale variableValue:(double)value variableValueMode:(long long)mode
{
    NSImageSymbolConfiguration *result = symbol_make(s,w,scale,nil,0,0,mode,0,value);
    objc_setAssociatedObject(result, &PearsSymbolExtrasKey, @{@"variableValue": @(finite_clamp(value,0,1,0))}, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return result;
}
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
- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    NSImageSymbolConfiguration *copy = symbol_make(_pointSize,_weight,_scale,_colors,_renderingStyle,
        _prefersMulticolor,_variableValueMode,_colorRenderingMode,
        [[symbol_extras(self) objectForKey:@"variableValue"] doubleValue]);
    objc_setAssociatedObject(copy, &PearsSymbolExtrasKey, symbol_extras(self), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return copy;
}
- (instancetype)configurationByApplyingConfiguration:(NSImageSymbolConfiguration *)other
{
    if (other == nil) return [self copy];
    BOOL otherColors = other->_colors != nil;
    long long style = other->_renderingStyle ?: _renderingStyle;
    NSArray *colors = otherColors ? other->_colors : _colors;
    if (otherColors && other->_renderingStyle == 0) style = 2;
    NSDictionary *extra = symbol_extras(other);
    return symbol_make(other->_pointSize ?: _pointSize, other->_weight ?: _weight,
        other->_scale ?: _scale, colors, style,
        other->_prefersMulticolor ? 1 : _prefersMulticolor,
        other->_variableValueMode ?: _variableValueMode,
        other->_colorRenderingMode ?: _colorRenderingMode,
        [[extra objectForKey:@"variableValue"] doubleValue]);
}
- (instancetype)_configurationBackfilledWithPointSize:(double)size weight:(double)weight scale:(long long)scale colors:(NSArray *)colors
{
    return symbol_make(_pointSize ?: size, _weight ?: weight, _scale ?: scale,
        _colors ?: colors, _renderingStyle, _prefersMulticolor, _variableValueMode,
        _colorRenderingMode, [[symbol_extras(self) objectForKey:@"variableValue"] doubleValue]);
}
- (instancetype)_configurationByApplyingFont:(id)font scale:(long long)scale
{
    double size = [font respondsToSelector:@selector(pointSize)] ? [font pointSize] : 0;
    return [self _configurationBackfilledWithPointSize:size weight:0 scale:scale colors:nil];
}
- (void)_getEffectivePointSize:(double *)size glyphWeight:(long long *)weight glyphSize:(long long *)glyphSize backfilledWithFont:(id)font scale:(long long)scale
{
    double effective = _pointSize ?: ([font respondsToSelector:@selector(pointSize)] ? [font pointSize] : 0);
    effective *= (_scale ?: scale) == 2 ? 0.85 : ((_scale ?: scale) == 3 ? 1.15 : 1.0);
    if (size) *size = effective;
    if (weight) *weight = (long long)lrint(_weight * 1000.0);
    if (glyphSize) *glyphSize = (long long)lrint(effective);
}
- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeDouble:_pointSize forKey:@"pointSize"]; [coder encodeDouble:_weight forKey:@"weight"];
    [coder encodeInteger:_scale forKey:@"scale"]; [coder encodeInteger:_renderingStyle forKey:@"renderingStyle"];
    [coder encodeObject:_colors forKey:@"colors"]; [coder encodeBool:_prefersMulticolor forKey:@"prefersMulticolor"];
    [coder encodeInteger:_variableValueMode forKey:@"variableValueMode"]; [coder encodeInteger:_colorRenderingMode forKey:@"colorRenderingMode"];
    [coder encodeDouble:[[symbol_extras(self) objectForKey:@"variableValue"] doubleValue] forKey:@"variableValue"];
}
- (instancetype)initWithCoder:(NSCoder *)coder
{
    NSSet *allowed = [NSSet setWithObjects:[NSArray class], [NSColor class], [NSNumber class], nil];
    NSArray *colors = [coder decodeObjectOfClasses:allowed forKey:@"colors"];
    double size = [coder decodeDoubleForKey:@"pointSize"], weight = [coder decodeDoubleForKey:@"weight"];
    long long scale = [coder decodeIntegerForKey:@"scale"], style = [coder decodeIntegerForKey:@"renderingStyle"];
    long long mode = [coder decodeIntegerForKey:@"variableValueMode"], colorMode = [coder decodeIntegerForKey:@"colorRenderingMode"];
    double value = [coder decodeDoubleForKey:@"variableValue"];
    if (!isfinite(size) || size < 0 || size > 10000 || !isfinite(weight) || weight < -1 || weight > 1 ||
        !isfinite(value) || value < 0 || value > 1 || scale < 0 || scale > 3 || style < 0 || style > 2 ||
        mode < 0 || mode > 2 || colorMode < 0 || colorMode > 2 || (colors && !validated_colors(colors))) return nil;
    if ((self = [self initWithPointSize:size weight:weight scale:scale colors:colors renderingStyle:style
        preferringMulticolor:[coder decodeBoolForKey:@"prefersMulticolor"] variableValueMode:mode colorRenderingMode:colorMode]))
        objc_setAssociatedObject(self, &PearsSymbolExtrasKey, @{@"variableValue": @(value)}, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return self;
}
- (BOOL)isEqual:(id)object
{
    if (object == self) return YES;
    if (![object isKindOfClass:[NSImageSymbolConfiguration class]]) return NO;
    NSImageSymbolConfiguration *other = object;
    return _pointSize == other->_pointSize && _weight == other->_weight && _scale == other->_scale &&
        _renderingStyle == other->_renderingStyle && _prefersMulticolor == other->_prefersMulticolor &&
        _variableValueMode == other->_variableValueMode && _colorRenderingMode == other->_colorRenderingMode &&
        ((_colors == other->_colors) || [_colors isEqual:other->_colors]) &&
        [[symbol_extras(self) objectForKey:@"variableValue"] isEqual:[symbol_extras(other) objectForKey:@"variableValue"]];
}
- (NSUInteger)hash
{
    NSUInteger h = [_colors hash];
    h = h * 31u + (NSUInteger)lrint(_pointSize * 1000); h = h * 31u + (NSUInteger)lrint((_weight + 1) * 1000);
    h = h * 31u + (NSUInteger)_scale; h = h * 31u + (NSUInteger)_renderingStyle;
    h = h * 31u + (NSUInteger)_prefersMulticolor; h = h * 31u + (NSUInteger)_variableValueMode;
    h = h * 31u + (NSUInteger)_colorRenderingMode;
    return h * 31u + [[symbol_extras(self) objectForKey:@"variableValue"] hash];
}
- (NSString *)description
{
    return [NSString stringWithFormat:@"<%@: %p; pointSize=%.3f, weight=%.3f, scale=%lld, renderingStyle=%lld, colors=%@, prefersMulticolor=%d, variableValueMode=%lld, colorRenderingMode=%lld>",
        NSStringFromClass([self class]), self, _pointSize, _weight, _scale, _renderingStyle, _colors,
        _prefersMulticolor, _variableValueMode, _colorRenderingMode];
}
- (NSString *)debugDescription { return [self description]; }
@end
