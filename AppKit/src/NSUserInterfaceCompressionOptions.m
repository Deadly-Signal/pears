// SPDX-License-Identifier: MIT
#import <AppKit/NSUserInterfaceCompressionOptions.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSMutableSet.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>

static NSUserInterfaceCompressionOptions *PearsCompressionOption(NSString *identifier)
{
    return [[NSUserInterfaceCompressionOptions alloc] initWithIdentifier:identifier];
}

@implementation NSUserInterfaceCompressionOptions
+ (BOOL)supportsSecureCoding { return YES; }
+ (instancetype)standardOptions
{
    return [[self alloc] initWithCompressionOptionsArray:@[
        [self hideTextOption], [self hideImagesOption], [self reduceMetricsOption]
    ]];
}
+ (instancetype)breakEqualWidthsOption { return PearsCompressionOption(@"breakEqualWidths"); }
+ (instancetype)hideImagesOption { return PearsCompressionOption(@"hideImages"); }
+ (instancetype)hideTextOption { return PearsCompressionOption(@"hideText"); }
+ (instancetype)hideTitleOption { return PearsCompressionOption(@"hideTitle"); }
+ (instancetype)hideImageOption { return [self hideImagesOption]; }
+ (instancetype)hideAXTitleOption { return PearsCompressionOption(@"hideAXTitle"); }
+ (instancetype)reduceMetricsOption { return PearsCompressionOption(@"reduceMetrics"); }
- (instancetype)init
{
    return [self initWithIdentifier:nil];
}
- (instancetype)initWithIdentifier:(id)identifier
{
    self = [super init];
    if (self != nil)
        _identifiers = identifier == nil ? [NSSet set] : [NSSet setWithObject:identifier];
    return self;
}
- (instancetype)initWithCompressionOptions:(NSUserInterfaceCompressionOptions *)options
{
    return [self initWithCompressionOptionsArray:options == nil ? @[] : @[options]];
}
- (instancetype)initWithCompressionOptionsArray:(NSArray *)options
{
    self = [super init];
    if (self == nil)
        return nil;
    NSMutableSet *identifiers = [NSMutableSet set];
    for (id option in options) {
        if ([option isKindOfClass:[NSUserInterfaceCompressionOptions class]])
            [identifiers unionSet:[option identifiers]];
        else if (option != nil)
            [identifiers addObject:option];
    }
    _identifiers = [identifiers copy];
    return self;
}
- (BOOL)isEmpty { return _identifiers.count == 0; }
- (NSSet *)identifiers { return _identifiers; }
- (BOOL)containsOptions:(NSUserInterfaceCompressionOptions *)options
{
    if (options == nil)
        return YES;
    for (id identifier in options.identifiers)
        if (![_identifiers containsObject:identifier])
            return NO;
    return YES;
}
- (BOOL)intersectsOptions:(NSUserInterfaceCompressionOptions *)options
{
    if (options == nil)
        return NO;
    for (id identifier in options.identifiers)
        if ([_identifiers containsObject:identifier])
            return YES;
    return NO;
}
- (instancetype)optionsByAddingOptions:(NSUserInterfaceCompressionOptions *)options
{
    if (options == nil || options.empty)
        return self;
    NSMutableSet *set = [_identifiers mutableCopy];
    [set unionSet:options.identifiers];
    NSUserInterfaceCompressionOptions *result = [[self class] alloc];
    result->_identifiers = [set copy];
    return result;
}
- (instancetype)optionsByRemovingOptions:(NSUserInterfaceCompressionOptions *)options
{
    if (options == nil || options.empty)
        return self;
    NSMutableSet *set = [_identifiers mutableCopy];
    [set minusSet:options.identifiers];
    NSUserInterfaceCompressionOptions *result = [[self class] alloc];
    result->_identifiers = [set copy];
    return result;
}
- (instancetype)compressedOptions { return self; }
- (BOOL)isEqual:(id)object
{
    return object == self || ([object isKindOfClass:[NSUserInterfaceCompressionOptions class]] &&
                              [_identifiers isEqual:[object identifiers]]);
}
- (NSUInteger)hash { return _identifiers.hash; }
- (NSString *)description { return [_identifiers description]; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; return self; }
- (void)encodeWithCoder:(NSCoder *)coder { [coder encodeObject:_identifiers forKey:@"identifiers"]; }
- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [super init];
    if (self != nil)
        _identifiers = [[coder decodeObjectForKey:@"identifiers"] copy] ?: [NSSet set];
    return self;
}
@end
